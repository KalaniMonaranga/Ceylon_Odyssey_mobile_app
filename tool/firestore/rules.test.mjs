import {readFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {test, before, after} from 'node:test';
import assert from 'node:assert/strict';
import {initializeTestEnvironment,assertSucceeds as ok,assertFails as denied} from '@firebase/rules-unit-testing';
import {doc,collection,query,where,getDoc,getDocs,setDoc,updateDoc,deleteDoc,serverTimestamp,Timestamp,setLogLevel} from 'firebase/firestore';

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
  for(const path of ['tourApplications','customTourRequests','other',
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
test('requests, applications and unknown paths stay closed',async()=>{
  for(const db of [guest,alice,admin]){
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
