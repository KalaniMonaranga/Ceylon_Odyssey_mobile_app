import {execFileSync} from 'node:child_process';
import {mkdtempSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {setTimeout as sleep} from 'node:timers/promises';

if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8181' ||
    process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099' ||
    process.env.GCLOUD_PROJECT !== 'demo-odyssey') {
  throw Error('Isolated demo emulators required');
}
const apk = process.argv[2];
if (!apk) throw Error('Pass the emulator smoke APK path');
const sdk = process.env.ANDROID_HOME || process.env.ANDROID_SDK_ROOT;
const adb = (...args) => execFileSync(sdk ? join(sdk,'platform-tools','adb') : 'adb',
  ['-s','emulator-5554',...args],{encoding:'utf8'}).trim();
const pkg = 'com.example.ceylon_odyssey';
const ports = ['tcp:9099','tcp:8181'];
if (/tcp:(9099|8181)/.test(adb('reverse','--list'))) throw Error('Existing port mapping');
const installed = adb('shell','pm','path',pkg);
if (!/^package:\/[^\n]+\/base\.apk$/.test(installed)) throw Error('Expected installed single APK');
execFileSync(process.execPath,['tool/firestore/seed.mjs','--emulator'],{stdio:'inherit'});
const backup = join(mkdtempSync(join(tmpdir(),'odyssey-smoke-')),'original.apk');
adb('pull',installed.slice(8),backup);
const mapped = [];
try {
  for (const port of ports) {
    adb('reverse',port,port);
    mapped.push(port);
  }
  adb('install','-r',apk);
  adb('shell','am','start','-n',pkg+'/.MainActivity');
  await sleep(3000);
  const pid = adb('shell','pidof',pkg);
  let result;
  for (let i=0;i<30 && !result;i++) {
    result = adb('logcat','-d','--pid='+pid,'-s','flutter').split('\n')
      .find(line=>line.includes('E1_SMOKE'));
    if (!result) await sleep(2000);
  }
  if (!result?.includes('E1_SMOKE PASS')) throw Error(result || 'Timed out');
  console.log('E1_SMOKE PASS');
} finally {
  try {
    adb('install','-r',backup);
    rmSync(backup);
  } finally {
    for (const port of mapped) adb('reverse','--remove',port);
  }
}
