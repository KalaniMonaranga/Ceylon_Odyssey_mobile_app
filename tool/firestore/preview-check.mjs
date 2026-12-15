// Offline only. No credentials, emulator or network required.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {existsSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';

const manifest = [
  ['demo-buddhist-heritage-pilgrimage',10,129000],
  ['demo-grand-sri-lanka-discovery',14,218000],
  ['demo-ancient-kingdoms-cultural-triangle',7,96500],
  ['demo-hill-country-escape',5,72500],
  ['demo-wildlife-adventure-expedition',8,148000],
  ['demo-tropical-beaches-sri-lanka',7,89500],
  ['demo-complete-sri-lanka-experience',20,319000]
];

const windows = process.platform === 'win32';
const tours = JSON.parse(execFileSync(windows ? 'cmd.exe' : 'dart',
  windows ? ['/d','/c','dart export_tours.dart'] : ['export_tours.dart'],
  {cwd:fileURLToPath(new URL('../',import.meta.url)), encoding:'utf8'}));

function fields(obj, names) {
  assert.deepEqual(Object.keys(obj).sort(), names.split(' ').sort());
}
function asset(path) {
  assert.match(path,/^assets\/images\/[a-z]+\.jpg$/);
  assert(existsSync(new URL('../../'+path,import.meta.url)));
}

// Count UTF-8 string bytes plus one, maps plus 32, and document path plus 16.
// Counting the ISO strings instead of 8-byte timestamps overestimates size.
function bytes(value, depth=0) {
  assert(depth<=20);
  if(typeof value==='string') return Buffer.byteLength(value)+1;
  if(typeof value==='number'){assert(Number.isSafeInteger(value));return 8;}
  if(Array.isArray(value)) return value.reduce((sum,v)=>sum+bytes(v,depth+1),0);
  assert(value && typeof value==='object');
  return Object.entries(value).reduce((sum,[k,v])=>sum+bytes(k)+bytes(v,depth+1),32);
}

assert.equal(tours.length,7);
assert.equal(tours.reduce((n,t)=>n+t.days.length,0),71);
for(const [i,t] of tours.entries()){
  fields(t,'id schemaVersion title summary description days nights categoryIds pricing departures version status createdAt updatedAt publishedAt contentProvenance archiveStatus whatsAppEnquiryContext durationDays displayOrder transportation inclusions exclusions exchangeRateLabel coverImageReference');
  assert.deepEqual([t.id,t.durationDays,t.pricing.samplePricePerTravellerCents],manifest[i]);
  assert.deepEqual([t.schemaVersion,t.status,t.archiveStatus,t.contentProvenance,t.displayOrder],
    [2,'published','active','illustrativeDemo',i]);
  assert.equal(t.days.length,t.durationDays);
  assert.equal(t.nights,t.durationDays-1);
  assert.deepEqual(t.departures,[]);
  asset(t.coverImageReference);
  for(const k of ['createdAt','updatedAt','publishedAt']) assert(Number.isFinite(Date.parse(t[k])));
  fields(t.pricing,'currencyCode samplePricePerTravellerCents provenance note');
  assert.deepEqual([t.pricing.provenance,t.pricing.currencyCode,t.exchangeRateLabel,t.pricing.note],
    ['illustrativeSample','USD','Demo exchange rates','']);
  for(const [j,d] of t.days.entries()){
    fields(d,'dayNumber title description stops'+(j<t.nights?' overnightAccommodation':''));
    assert.equal(d.dayNumber,j+1);
    assert(d.stops.length>=2);
    if(j<t.nights){
      fields(d.overnightAccommodation,'name address confirmation');
      assert.equal(d.overnightAccommodation.confirmation,'unconfirmed');
    }
    for(const [k,s] of d.stops.entries()){
      fields(s,'id sequence type title description externalMapUrl'+(s.destinationId?' imageReference destinationId':''));
      assert.equal(s.sequence,k+1);
      if(s.imageReference) asset(s.imageReference);
      assert(s.externalMapUrl.startsWith('https://www.google.com/maps/search/?api=1&query='));
    }
  }
  assert.doesNotMatch(JSON.stringify(t),/@|BEGIN .*PRIVATE KEY|[+]\d{7,}/i);
  const size=bytes(t)+bytes('tourPackages')+bytes(t.id)+16;
  assert(size<1048576);
  console.log(t.id,size,'bytes upper bound');
}
console.log('SHA256',createHash('sha256').update(JSON.stringify(tours)).digest('hex'));
