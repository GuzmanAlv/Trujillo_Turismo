const {spawnSync} = require('node:child_process');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const {isDeepStrictEqual} = require('node:util');
const {initializeApp, applicationDefault} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');

const root = resolve(__dirname, '../..');
const mode = process.argv[2];
if (!['--plan', '--dry-run', '--apply'].includes(mode)) {
  throw Error('Uso: node scripts/import-flyers.js --plan|--dry-run|--apply');
}

const exportResult = spawnSync('dart', ['run', 'tool/export_flyers_firestore.dart'], {
  cwd: root,
  encoding: 'utf8',
  shell: process.platform === 'win32',
});
if (exportResult.status !== 0) {
  throw Error(exportResult.stderr || exportResult.error?.message || 'Falló la exportación.');
}
const records = JSON.parse(exportResult.stdout);
const ids = Object.keys(records);
if (ids.length !== 11) throw Error('La carga debe incluir exactamente 11 eventos.');

const config = JSON.parse(readFileSync(resolve(root, 'config/local.json'), 'utf8'));
const projectId = config.FIREBASE_PROJECT_ID;
if (!projectId || typeof projectId !== 'string') {
  throw Error('Falta FIREBASE_PROJECT_ID en config/local.json.');
}
console.log(`Proyecto: ${projectId}; eventos preparados: ${ids.length}`);
if (mode === '--plan') {
  for (const id of ids) console.log(`${id}: ${records[id].title}`);
  process.exit(0);
}

async function run() {
  initializeApp({credential: applicationDefault(), projectId});
  const db = getFirestore();
  const refs = ids.map((id) => db.collection('events').doc(id));
  const snapshots = await db.getAll(...refs);
  const missing = [];
  const unchanged = [];
  const conflicting = [];
  snapshots.forEach((snapshot, index) => {
    const id = ids[index];
    if (!snapshot.exists) missing.push(id);
    else if (isDeepStrictEqual(snapshot.data(), records[id])) unchanged.push(id);
    else conflicting.push(id);
  });
  console.log(`Nuevos: ${missing.length}; idénticos: ${unchanged.length}; distintos: ${conflicting.length}`);
  if (conflicting.length) {
    throw Error(`No se sobrescribieron estos documentos: ${conflicting.join(', ')}`);
  }
  if (mode === '--dry-run' || !missing.length) return;
  const batch = db.batch();
  for (const id of missing) batch.create(db.collection('events').doc(id), records[id]);
  await batch.commit();
  const verified = await db.getAll(...missing.map((id) => db.collection('events').doc(id)));
  if (verified.some((snapshot, index) => !isDeepStrictEqual(snapshot.data(), records[missing[index]]))) {
    throw Error('La verificación posterior a la carga no coincidió con los datos preparados.');
  }
  console.log(`Creados y verificados: ${missing.length}`);
}

run().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
