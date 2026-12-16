import {initializeApp, deleteApp} from 'firebase-admin/app';
import {getAuth} from 'firebase-admin/auth';

if (process.env.GCLOUD_PROJECT !== 'demo-odyssey' ||
    process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099') {
  throw Error('A local demo Auth emulator is required');
}

const email = process.env.STAGE_E2_TEST_EMAIL;
const password = process.env.STAGE_E2_TEST_PASSWORD;
if (!email?.endsWith('@example.invalid') || !password) {
  throw Error('A synthetic test identity is required');
}

const app = initializeApp({projectId: 'demo-odyssey'});
try {
  const identity = await getAuth(app).createUser({
    email,
    password,
    emailVerified: true,
    displayName: 'Emulator Applicant',
  });
  if (!identity.emailVerified) throw Error('Test identity is not verified');
  console.log('Created verified test identity in the Auth emulator.');
} finally {
  await deleteApp(app);
}
