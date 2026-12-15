import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {initializeApp, deleteApp, applicationDefault} from 'firebase-admin/app';
import {getFirestore, Timestamp} from 'firebase-admin/firestore';

const local = 'demo-odyssey';
const project = 'ceylon-odyssey-mobile-app';
const args = process.argv.slice(2).join(' ');
const emulator = args === '--emulator';
const live = args === '--apply-reviewed ' + project;
if (args && !emulator && !live) throw Error('Invalid mode');
if (emulator && process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8181')
  throw Error('Local emulator required');
if (live && process.env.FIRESTORE_EMULATOR_HOST) throw Error('Ambiguous target');
const windows = process.platform === 'win32';
const tours = JSON.parse(execFileSync(windows ? 'cmd.exe' : 'dart',
  windows ? ['/d','/c','dart export_tours.dart'] : ['export_tours.dart'],
  {cwd:fileURLToPath(new URL('../',import.meta.url)), encoding:'utf8'}));
console.table(tours.map(t => ({id:t.id, days:t.days.length, nights:t.nights,
  usdCents:t.pricing.samplePricePerTravellerCents, cover:t.coverImageReference})));
console.log('71 days · illustrative prices · demo exchange rates');
if (!args) {
  console.log('Dry run only. No Firebase connection. Existing IDs will be skipped.');
} else {
  const app = initializeApp(emulator ? {projectId:local} :
    {projectId:project, credential:applicationDefault()});
  try {
    const db = getFirestore(app);
    for (const tour of tours) {
      for (const field of ['createdAt','updatedAt','publishedAt'])
        tour[field] = Timestamp.fromDate(new Date(tour[field]));
      try {
        await db.collection('tourPackages').doc(tour.id).create(tour);
        console.log('Created', tour.id);
      } catch (e) {
        if (e.code !== 6) throw e;
        console.log('Skipped existing', tour.id);
      }
    }
  } finally { await deleteApp(app); }
}
