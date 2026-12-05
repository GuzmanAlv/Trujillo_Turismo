const fs = require('node:fs');
const path = require('node:path');
const {initializeApp, applicationDefault} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const root = path.resolve(__dirname, '../..');
const mode = process.argv[2];
if (!['--plan', '--apply'].includes(mode)) throw Error('Usa --plan o --apply');
const venues = JSON.parse(fs.readFileSync(path.join(root, 'tool/verified_event_locations.json'), 'utf8'));
const config = JSON.parse(fs.readFileSync(path.join(root, 'config/local.json'), 'utf8'));
process.env.GOOGLE_CLOUD_QUOTA_PROJECT ||= config.FIREBASE_PROJECT_ID;
initializeApp({credential: applicationDefault(), projectId: config.FIREBASE_PROJECT_ID});
(async () => {
  const db = getFirestore();
  const patches = venues.flatMap(v => v.ids.map(id => ({id, patch: {
    latitude: v.latitude, longitude: v.longitude, approximateLocation: false,
    locationSource: v.source, ...(v.venue ? {venue: v.venue} : {}),
  }})));
  const before = [];
  await db.runTransaction(async tx => {
    const docs = await tx.getAll(...patches.map(x => db.collection('events').doc(x.id)));
    before.length = 0;
    for (let i = 0; i < patches.length; i++) {
      const {id, patch} = patches[i], doc = docs[i];
      if (!doc.exists || doc.data().published !== true) throw Error('Evento publicado no encontrado: '+id);
      before.push({id, latitude:doc.data().latitude, longitude:doc.data().longitude, venue:doc.data().venue, approximateLocation:doc.data().approximateLocation});
      if (mode === '--apply') tx.update(doc.ref, patch);
    }
    if (mode === '--apply') fs.writeFileSync(path.join(root,'.dart_tool/event-location-backup.json'), JSON.stringify(before,null,2));
  });
  if (mode === '--apply') {
    const docs = await db.getAll(...patches.map(x => db.collection('events').doc(x.id)));
    for (let i=0;i<docs.length;i++) for (const [key,value] of Object.entries(patches[i].patch)) {
      if (docs[i].data()[key] !== value) throw Error('No coincide: '+patches[i].id+' '+key);
    }
  }
  console.log(JSON.stringify({mode, project:config.FIREBASE_PROJECT_ID, locations:patches, verified:mode==='--apply'},null,2));
})().catch(e=>{console.error(e.message);process.exitCode=1});
