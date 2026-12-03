const {initializeApp,applicationDefault} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const uid=process.argv[2];
if(!uid) throw Error('Uso: node scripts/grant-admin.js UID');
initializeApp({credential:applicationDefault()});
(async()=>{const auth=getAuth();const user=await auth.getUser(uid);await auth.setCustomUserClaims(uid,{...user.customClaims,admin:true});console.log('Administrador asignado. Cierra sesión y vuelve a ingresar.');})();
