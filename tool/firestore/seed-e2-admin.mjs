import {initializeApp, deleteApp} from 'firebase-admin/app';
import {getAuth} from 'firebase-admin/auth';
import {getFirestore, Timestamp} from 'firebase-admin/firestore';

if (process.env.GCLOUD_PROJECT !== 'demo-odyssey' ||
    process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099' ||
    process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8181') {
  throw Error('A local demo Auth and Firestore emulator is required');
}

const email = process.env.STAGE_E2_ADMIN_EMAIL;
const password = process.env.STAGE_E2_ADMIN_PASSWORD;
if (!email?.endsWith('@example.invalid') || !password) {
  throw Error('A synthetic administrator identity is required');
}

const app = initializeApp({projectId: 'demo-odyssey'});
try {
  const auth = getAuth(app);
  let identity;
  try {
    identity = await auth.createUser({
      email,
      password,
      emailVerified: true,
      displayName: 'Emulator Administrator',
    });
  } catch (error) {
    if (error.code !== 'auth/email-already-exists') throw error;
    identity = await auth.getUserByEmail(email);
    await auth.updateUser(identity.uid, {
      password,
      emailVerified: true,
      displayName: 'Emulator Administrator',
    });
  }
  await auth.setCustomUserClaims(identity.uid, {admin: true});

  const db = getFirestore(app);
  const arrival = new Date();
  arrival.setUTCDate(arrival.getUTCDate() + 14);
  arrival.setUTCHours(0, 0, 0, 0);
  const departure = new Date(arrival);
  departure.setUTCDate(departure.getUTCDate() + 1);
  const createdAt = Timestamp.now();
  await db.collection('customTourRequests').doc('AdminRequest00000001').set({
    id: 'AdminRequest00000001',
    ownerUid: 'emulator-sample-customer',
    schemaVersion: 1,
    contact: {
      fullName: 'Sample Enquiry Customer',
      email: 'sample-customer@example.invalid',
      countryOfResidence: 'Canada',
      phone: '+14165550100',
      callingCode: '+1',
    },
    adults: 2,
    children: 1,
    arrivalDate: Timestamp.fromDate(arrival),
    departureDate: Timestamp.fromDate(departure),
    durationDays: 2,
    specialRequirements: 'Vegetarian meals',
    flexibleDates: false,
    destinations: 'Kandy',
    interests: 'Culture',
    activities: 'Temple visits',
    accommodationPreference: 'Guesthouse',
    transportationPreference: 'Private vehicle',
    budgetMinor: null,
    budgetCurrency: null,
    status: 'submitted',
    createdAt,
    updatedAt: createdAt,
  });
  console.log('Seeded the emulator-only administrator and sample enquiry.');
} finally {
  await deleteApp(app);
}
