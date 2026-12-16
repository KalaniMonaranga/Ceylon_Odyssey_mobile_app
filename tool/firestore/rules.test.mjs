import {readFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {test, before, after} from 'node:test';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds as ok,assertFails as denied} from '@firebase/rules-unit-testing';
import {createServer} from 'node:net';
import {initializeApp,deleteApp} from 'firebase/app';
import {runTransaction,connectFirestoreEmulator,getFirestore,getDocFromServer,doc,collection,query,where,getDoc,getDocs,setDoc,updateDoc,deleteDoc,serverTimestamp,Timestamp,setLogLevel} from 'firebase/firestore';

let env,guest,alice,bob,admin,unverified,invalid;
const tour=(id,status='published',archiveStatus='active')=>({
  id,title:'Test',status,archiveStatus,days:[{dayNumber:1}],durationDays:1,
  schemaVersion:2,contentProvenance:'illustrativeDemo',
  createdAt:Timestamp.now(),updatedAt:Timestamp.now()
});
const profile=()=>({
  fullName:'Alice Test',email:'alice@example.com',countryOfResidence:'Canada',
  nationality:'Canada',phoneNumber:'+14165550100',preferredCurrency:'CAD',
  preferredLanguage:'English',createdAt:serverTimestamp(),updatedAt:serverTimestamp()
});
before(async()=>{
  setLogLevel('silent');
  env=await initializeTestEnvironment({projectId:'demo-odyssey-rules',firestore:{
    host:'127.0.0.1',port:8181,rules:readFileSync(new URL('../../firestore.rules',import.meta.url),'utf8')
  }});
  await env.clearFirestore();
  guest=env.unauthenticatedContext().firestore();
  const user=(id,claims={})=>env.authenticatedContext(id,{email:id+'@example.com',email_verified:true,...claims}).firestore();
  alice=user('alice'); bob=user('bob'); admin=user('staff',{admin:true});
  unverified=user('pending',{admin:true,email_verified:false}); invalid=user('invalid',{admin:'true'});
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore();
    for(const t of [tour('public'),tour('draft','draft'),tour('hidden','published','archived')]){
      await setDoc(doc(db,'tourPackages',t.id),t);
    }
    await setDoc(doc(db,'companySettings/private'),{internal:true});
    await setDoc(doc(db,'companySettings/public'),{displayName:'Test'});
  });
});
after(async()=>{await env?.cleanup();});

test('public reads need both publication and active state',async()=>{
  for(const db of [guest,alice]){
    const tours=collection(db,'tourPackages');
    await ok(getDoc(doc(tours,'public')));
    await denied(getDoc(doc(tours,'draft')));
    await denied(getDoc(doc(tours,'hidden')));
    await denied(getDocs(tours));
    await denied(getDocs(query(tours,where('status','==','published'))));
    const visible=await ok(getDocs(query(tours,where('status','==','published'),where('archiveStatus','==','active'))));
    assert.deepEqual(visible.docs.map(d=>d.id),['public']);
  }
});

test('incomplete filters, unpublished and incomplete documents stay private',async()=>{
  await env.withSecurityRulesDisabled(async ctx=>{
    const db=ctx.firestore();
    const missing=tour('missing');
    delete missing.archiveStatus;
    await setDoc(doc(db,'tourPackages/missing'),missing);
    await setDoc(doc(db,'tourPackages/withdrawn'),tour('withdrawn','unpublished'));
  });
  for(const db of [guest,alice,unverified,invalid]){
    const tours=collection(db,'tourPackages');
    await denied(getDocs(query(tours,where('archiveStatus','==','active'))));
    await denied(getDocs(query(tours,where('status','==','published'),where('archiveStatus','==','archived'))));
    await denied(getDoc(doc(tours,'missing')));
    await denied(getDoc(doc(tours,'withdrawn')));
  }
});

test('even verified administrators cannot publish extra private fields',async()=>{
  const ref=doc(admin,'tourPackages/redaction');
  await denied(setDoc(ref,{...tour('redaction'),customerEmail:'test@example.com'}));
  await ok(setDoc(ref,tour('redaction')));
  await denied(updateDoc(ref,{internalNotes:'private'}));
  await denied(updateDoc(ref,{pricing:{currencyCode:'USD',supplierCost:100}}));
  await denied(updateDoc(ref,{pricing:{lkrPricing:{margin:100}}}));
});

test('users cannot forge identity, timestamps or claim maps at creation',async()=>{
  const ref=doc(bob,'users/bob');
  const valid={...profile(),email:'bob@example.com'};
  for(const patch of [{uid:'bob'},{role:'admin'},{claims:{admin:true}},
    {createdAt:Timestamp.fromMillis(0)},{updatedAt:Timestamp.fromMillis(0)}]){
    await denied(setDoc(ref,{...valid,...patch}));
  }
  await denied(setDoc(doc(guest,'users/bob'),valid));
  await denied(setDoc(doc(alice,'users/bob'),profile()));
  await ok(setDoc(ref,valid));
  await denied(updateDoc(ref,{updatedAt:Timestamp.fromMillis(0)}));
  await denied(deleteDoc(doc(alice,'users/bob')));
  await denied(deleteDoc(doc(guest,'users/bob')));
  await denied(getDocs(collection(admin,'users')));
});

test('company settings reject unverified edits and private writes',async()=>{
  for(const db of [guest,bob,invalid,unverified,admin]){
    const privateDoc=doc(db,'companySettings/private');
    await denied(updateDoc(privateDoc,{internal:false}));
    await denied(deleteDoc(privateDoc));
    await denied(getDoc(doc(db,'companySettings/other')));
    await denied(deleteDoc(doc(db,'companySettings/public')));
    if(db!==admin) await denied(updateDoc(doc(db,'companySettings/public'),{displayName:'Other'}));
  }
});

test('locked paths reject list, update and delete even on existing documents',async()=>{
  for(const path of ['other',
    'users/alice/roles','tourPackages/public/private','companySettings/public/nested']){
    await env.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),path,'existing'),{uid:'alice'}));
    for(const db of [guest,alice,admin]){
      const ref=doc(db,path,'existing');
      await denied(getDoc(ref));
      await denied(getDocs(collection(db,path)));
      await denied(updateDoc(ref,{uid:'bob'}));
      await denied(deleteDoc(ref));
    }
  }
});
test('missing, invalid and unverified claims cannot edit tours',async()=>{
  for(const db of [guest,alice,invalid,unverified]){
    await denied(getDoc(doc(db,'tourPackages/draft')));
    await denied(setDoc(doc(db,'tourPackages/new'),tour('new')));
    await denied(updateDoc(doc(db,'tourPackages/public'),{title:'Changed'}));
    await denied(deleteDoc(doc(db,'tourPackages/public')));
  }
});
test('verified admin may create and archive, but cannot change identity or delete',async()=>{
  const ref=doc(admin,'tourPackages/managed');
  await ok(setDoc(ref,tour('managed','draft')));
  await ok(getDoc(ref));
  await ok(updateDoc(ref,{archiveStatus:'archived'}));
  await denied(updateDoc(ref,{id:'another'}));
  await denied(updateDoc(ref,{createdAt:serverTimestamp()}));
  await denied(deleteDoc(ref));
});
test('profile ownership, protected fields and server timestamps',async()=>{
  const ref=doc(alice,'users/alice');
  await denied(setDoc(ref,{...profile(),admin:true}));
  await denied(setDoc(doc(alice,'users/bob'),profile()));
  await ok(setDoc(ref,profile()));
  await ok(getDoc(ref));
  await ok(updateDoc(ref,{preferredCurrency:'EUR',updatedAt:serverTimestamp()}));
  for(const patch of [{uid:'bob'},{role:'admin'},{admin:true},{claims:{admin:true}},
    {email:'bob@example.com'},{createdAt:serverTimestamp()},{preferredCurrency:'BAD'},{phoneNumber:'abc'}]){
    await denied(updateDoc(ref,{...patch,updatedAt:serverTimestamp()}));
  }
  await denied(deleteDoc(ref));
  await denied(getDocs(collection(alice,'users')));
  for(const db of [guest,bob,admin]){
    await denied(getDoc(doc(db,'users/alice')));
    await denied(updateDoc(doc(db,'users/alice'),{fullName:'Other',updatedAt:serverTimestamp()}));
  }
});
test('public settings are separate from private settings',async()=>{
  await ok(setDoc(doc(admin,'companySettings/public'),{displayName:'Test'}));
  await ok(getDoc(doc(guest,'companySettings/public')));
  await denied(setDoc(doc(alice,'companySettings/public'),{displayName:'Test'}));
  await denied(setDoc(doc(admin,'companySettings/public'),{displayName:'Test',secret:'forbidden'}));
  await ok(getDoc(doc(admin,'companySettings/private')));
  for(const db of [guest,alice,unverified,invalid]){
    await denied(getDoc(doc(db,'companySettings/private')));
    await denied(getDocs(collection(db,'companySettings')));
  }
});
test('guests and customers cannot probe invalid ids or unknown paths',async()=>{
  for(const db of [guest,alice]){
    for(const path of ['tourApplications/a','customTourRequests/a','unknown/a','users/alice/nested/a']){
      await denied(getDoc(doc(db,path)));
      await denied(setDoc(doc(db,path),{uid:'alice'}));
    }
  }
});

test('all seven exported documents pass admin writes and public reads',async()=>{
  const windows=process.platform==='win32';
  const tours=JSON.parse(execFileSync(windows?'cmd.exe':'dart',
    windows?['/d','/c','dart export_tours.dart']:['export_tours.dart'],
    {cwd:fileURLToPath(new URL('../',import.meta.url)),encoding:'utf8'}));
  assert.equal(tours.length,7);
  for(const t of tours){
    for(const k of ['createdAt','updatedAt','publishedAt']) t[k]=Timestamp.fromDate(new Date(t[k]));
    await ok(setDoc(doc(admin,'tourPackages',t.id),t));
    const result=await ok(getDoc(doc(guest,'tourPackages',t.id)));
    assert.equal(result.data().days.length,t.durationDays);
  }
});

test('rollback rules deny guests, owners and verified admins',async()=>{
  const rollback=await initializeTestEnvironment({projectId:'demo-odyssey-rollback',firestore:{
    host:'127.0.0.1',port:8181,rules:readFileSync(new URL('rollback/firestore.rules',import.meta.url),'utf8')
  }});
  try{
    await rollback.withSecurityRulesDisabled(ctx=>setDoc(doc(ctx.firestore(),'tourPackages/public'),tour('public')));
    for(const context of [rollback.unauthenticatedContext(),rollback.authenticatedContext('alice'),
        rollback.authenticatedContext('staff',{admin:true,email_verified:true})]){
      const db=context.firestore();
      await denied(getDoc(doc(db,'tourPackages/public')));
      await denied(setDoc(doc(db,'tourPackages/public'),tour('public')));
    }
  }finally{await rollback.cleanup();}
});

const day = offset => Timestamp.fromMillis((Math.floor(Date.now()/86400000)+offset)*86400000);
const status = value => ({status:value,updatedAt:serverTimestamp()});
function request(id,custom) {
  return {
    id,ownerUid:'alice',schemaVersion:1,createdAt:serverTimestamp(),...status('submitted'),
    contact:{fullName:'Alice Test',email:'alice@example.com',countryOfResidence:'Canada',
      phone:'+14165550100',callingCode:'+1'},
    adults:2,children:1,arrivalDate:day(10),departureDate:day(10),durationDays:1,specialRequirements:'',
    ...(custom ? {flexibleDates:false,destinations:'Kandy',interests:'Culture',activities:'',
      accommodationPreference:'',transportationPreference:'',budgetMinor:null,budgetCurrency:null} :
      {packageId:'priced',packageTitle:'Test',packageVersion:1,displayCurrency:'EUR',
       pricingSnapshot:{usdUnitCents:1001,provenance:'illustrativeSample',currency:'EUR',rateSource:'demo-v1',
         rateScaled:92,scale:100,rounding:'halfUp',unitMinor:921,totalUsdCents:3003,totalMinor:2763}})
  };
}

test('publish isolated price fixture',async()=>{
  await ok(setDoc(doc(admin,'tourPackages/priced'),{...tour('priced'),version:1,
    pricing:{currencyCode:'USD',samplePricePerTravellerCents:1001,provenance:'illustrativeSample'}}));
});

for(const path of ['tourApplications','customTourRequests']){
  const custom=path==='customTourRequests';
  test(path+' private reads, immutable payload, owner withdrawal',async()=>{
    const ref=doc(collection(alice,path));
    const data=request(ref.id,custom);
    const other=db=>doc(db,path,ref.id);
    const anon=env.authenticatedContext('alice',{firebase:{sign_in_provider:'anonymous'}}).firestore();
    await denied(setDoc(other(anon),data));
    for(const db of [guest,bob]) await denied(setDoc(other(db),data));
    await ok(setDoc(ref,data));
    await ok(getDoc(ref));
    await ok(getDoc(other(admin)));
    await denied(getDoc(other(anon)));
    await denied(getDocs(collection(alice,path)));
    await ok(getDocs(query(collection(alice,path),where('ownerUid','==','alice'))));
    for(const db of [guest,bob,invalid,unverified]){
      await denied(getDoc(other(db)));
      await denied(getDocs(query(collection(db,path),where('ownerUid','==','alice'))));
      await denied(updateDoc(other(db),status('withdrawn')));
      await denied(updateDoc(other(db),status('underReview')));
    }
    for(const change of [{ownerUid:'bob'},{admin:true},{createdAt:serverTimestamp()},
      {adults:3},{pricingSnapshot:null},{contact:{...data.contact,role:'admin'}}]){
      await denied(updateDoc(ref,{...status('withdrawn'),...change}));
    }
    for(const next of ['underReview','approved','rejected']) await denied(updateDoc(ref,status(next)));
    await denied(setDoc(ref,data));
    await denied(deleteDoc(ref));
    await ok(updateDoc(ref,status('withdrawn')));
    await denied(updateDoc(other(admin),status('underReview')));
  });

  test(path+' review lifecycle and self-review protection',async()=>{
    for(const result of ['approved','rejected','withdrawn']){
      const ref=doc(collection(alice,path));
      await ok(setDoc(ref,request(ref.id,custom)));
      const staff=doc(admin,path,ref.id);
      await denied(updateDoc(staff,status('approved')));
      await ok(updateDoc(staff,status('underReview')));
      await denied(updateDoc(ref,status('approved')));
      await ok(updateDoc(result==='withdrawn'?ref:staff,status(result)));
      await denied(updateDoc(ref,status('withdrawn')));
      await denied(updateDoc(staff,status('underReview')));
    }
    const own=doc(collection(admin,path));
    await ok(setDoc(own,{...request(own.id,custom),ownerUid:'staff'}));
    await denied(updateDoc(own,status('underReview')));
  });

  test(path+' rejects malformed records and fabricated prices',async()=>{
    const ref=doc(collection(alice,path)), data=request(ref.id,custom);
    const changes=[{ownerUid:'bob'},{admin:true},{status:'approved'},{schemaVersion:2},{id:'other'},
      {createdAt:day(-1)},{updatedAt:day(-1)},{adults:0},{adults:1.2},{children:-1},{children:21},
      {contact:{}},{contact:{...data.contact,callingCode:'+94'}},{contact:{...data.contact,admin:true}},
      {contact:{...data.contact,email:'invalid'}},{specialRequirements:'a'.repeat(2001)},
      {arrivalDate:day(-1)},{departureDate:day(9)},{arrivalDate:null},{durationDays:2}];
    if(custom){
      changes.push({budgetMinor:0,budgetCurrency:'USD'},{budgetMinor:1.5,budgetCurrency:'USD'},
        {budgetMinor:20},{budgetCurrency:'USD'},{destinations:['x']},{activities:'z'.repeat(1001)});
    }else{
      changes.push({packageId:'hidden'},{packageTitle:'fake'},{packageVersion:2},{pricingSnapshot:null});
      for(const bad of [{provenance:'companyApproved'},{totalMinor:0},{usdUnitCents:999},
        {rateScaled:1},{rateSource:'live'},{quotation:true},{scale:100.1}]){
        changes.push({pricingSnapshot:{...data.pricingSnapshot,...bad}});
      }
    }
    for(const change of changes) await denied(setDoc(ref,{...data,...change}));
    if(custom) await ok(setDoc(ref,{...data,flexibleDates:true,arrivalDate:null,departureDate:null,
      budgetMinor:50000,budgetCurrency:'USD'}));
  });

  test(path+' offline transaction never queues, concurrent retries create once',async()=>{
    const db=env.authenticatedContext('alice',{email:'alice@example.com'}).firestore();
    const ref=doc(collection(db,path)), id=ref.id;
    const submit=(client=db)=>runTransaction(client,async tx=>{
      const ref=doc(client,path,id);
      const existing=await tx.get(ref);
      if(existing.exists()) return false;
      tx.set(ref,request(ref.id,custom));
      return true;
    },{maxAttempts:1});
    // disableNetwork alone does not block standalone transaction RPCs in Node.
    // Drop the connection before any request can reach the demo emulator.
    const drop=createServer(socket=>socket.destroy());
    await new Promise(resolve=>drop.listen(0,'127.0.0.1',resolve));
    const app=initializeApp({projectId:'demo-odyssey-rules'},'offline-'+path);
    try {
      const offline=getFirestore(app);
      connectFirestoreEmulator(offline,'127.0.0.1',drop.address().port,{mockUserToken:{sub:'alice'}});
      await assert.rejects(submit(offline),error=>['unavailable','cancelled'].includes(error.code));
    } finally {
      drop.close();
      await deleteApp(app);
    }
    assert.equal((await getDocFromServer(ref)).exists(),false);
    const attempts=await Promise.allSettled([submit(),submit()]);
    assert.equal(attempts.filter(a=>a.value===true).length,1);
    assert.equal(await submit(),false);
    assert.equal((await getDocFromServer(ref)).data().status,'submitted');
  });
}
