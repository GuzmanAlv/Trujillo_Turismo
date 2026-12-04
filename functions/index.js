'use strict';
const {onRequest} = require('firebase-functions/v2/https');
const {defineSecret, defineString} = require('firebase-functions/params');
const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {validateRoute} = require('./routes-contract');
initializeApp();
const routesKey = defineSecret('GOOGLE_ROUTES_API_KEY');
const runtimeAccount = defineString('TRAMA_RUNTIME_SERVICE_ACCOUNT');
exports.computeRoute = onRequest({region:'us-central1', invoker:'public', serviceAccount:runtimeAccount, secrets:[routesKey], timeoutSeconds:30, maxInstances:3, cors:false}, async (req,res) => {
  res.set('Cache-Control','no-store');
  if (req.method !== 'POST') return res.status(405).json({error:'Método no permitido'});
  let user;
  try {
    const token = /^Bearer (.+)$/.exec(req.headers.authorization || '')?.[1];
    if (!token) return res.status(401).json({error:'Inicia sesión'});
    user = await getAuth().verifyIdToken(token);
  } catch { return res.status(401).json({error:'Sesión inválida'}); }
  let body;
  try { body = validateRoute(req.body); } catch (e) { return res.status(400).json({error:e.message}); }
  // Fixed minute buckets, stored server-side and never writable by clients.
  const now = Date.now(), bucket = Math.floor(now/60000);
  const ref = getFirestore().collection('_routeLimits').doc(user.uid);
  try {
    await getFirestore().runTransaction(async tx => {
      const old = (await tx.get(ref)).data();
      const count = old?.bucket === bucket ? old.count : 0;
      if (count >= 10) throw new Error('RATE_LIMIT');
      tx.set(ref,{bucket,count:count+1,expiresAt:Timestamp.fromMillis(now+3600000)});
    });
  } catch (e) { return res.status(e.message === 'RATE_LIMIT' ? 429 : 503).json({error:'Inténtalo más tarde'}); }
  try {
    const upstream = await fetch('https://routes.googleapis.com/directions/v2:computeRoutes',{
      method:'POST',signal:AbortSignal.timeout(15000),headers:{'Content-Type':'application/json',
        'X-Goog-Api-Key':routesKey.value(), 'X-Goog-FieldMask':'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline'},body:JSON.stringify(body)});
    if (!upstream.ok) return res.status(502).json({error:'El servicio de rutas no está disponible'});
    return res.status(200).json(await upstream.json());
  } catch { return res.status(502).json({error:'No se pudo consultar Google Routes'}); }
});
