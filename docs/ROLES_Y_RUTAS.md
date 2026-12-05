# Roles, revisión y Google Routes

## Flujo de roles

1. Mi perfil → Quiero ser organizador: enviar organización, contacto, actividad y enlace de referencia.
2. El administrador entra a Mi perfil → Administración y actualiza la bandeja. Puede aprobar o rechazar con motivo.
3. La aprobación concede el rol organizador. Actualizar el estado en «Mi espacio de organizador» para verlo.
4. Solo los organizadores aprobados y administradores pueden crear o editar borradores. Cada evento debe incluir foto, fecha futura, precio, dirección y coordenadas reales antes de enviarlo a revisión.
5. Organizador aprobado → crear/editar borrador → enviar a revisión. Los eventos pendientes o publicados no son editables por su autor.
6. Administrador → revisar datos → publicar o rechazar. Un rechazo permite corregir el borrador y reenviarlo. Solo los publicados aparecen en el catálogo público.

Las bandejas se actualizan con el botón Actualizar; no son suscripciones en tiempo real. No hay retirada/edición de publicaciones aprobadas en esta etapa.

La foto se elige de la galería con vista previa y se reduce hasta 1000 × 1000 y calidad 65. Se acepta un máximo de 200 KB; si todavía es mayor se pide otra imagen. Se guarda codificada en `imageBase64` junto con el evento para compartirla entre dispositivos, sin depender de rutas locales. `firestore.indexes.json` excluye ese campo de los índices. Para un catálogo de mayor volumen conviene migrar las imágenes a almacenamiento de objetos.

### Demo local (sin claves)

`flutter run --dart-define=DEMO_ADMIN_EMAIL=admin@example.test`

Registrar esa cuenta de prueba en el dispositivo. Registrar otra cuenta, solicitar acceso y cambiar a la cuenta demo administradora para aprobarla. Las solicitudes y las publicaciones se comparten en el registro local de ese dispositivo; favoritos y preferencias siguen por cuenta. El correo de administrador de demo es optativo y solo funciona cuando Firebase está desactivado. Nunca usarlo como autorización en producción.

Los borradores y solicitudes antiguos se migran una sola vez por cuenta a este registro; las coordenadas y el precio faltantes pueden completarse abriendo el borrador.

### Firebase real y primer administrador

Configurar `config/local.json` a partir del ejemplo y activar Email/Password. Crear las cuentas en la app. Copiar el UID del administrador desde Firebase Authentication. Con credenciales de servidor propias (Application Default Credentials), ejecutar:

```sh
cd functions
npm ci
node scripts/grant-admin.js UID_DEL_ADMINISTRADOR
```

El script conserva otras custom claims y añade `admin: true`. El usuario debe volver a entrar. No existe selector de rol ni contraseña administradora dentro de la app. Las aprobaciones escriben `roles/{uid}.organizer`; el cliente no puede otorgarse ese permiso.

Desplegar las reglas en el proyecto elegido:

```sh
firebase deploy --only firestore:rules --project ID_PROYECTO
```

Colecciones: `organizerApplications/{uid}`, `roles/{uid}`, `eventSubmissions/{id}` y `events/{id}`. El administrador publica la revisión y el evento en una transacción. El catálogo consulta `published == true`. Las reglas impiden leer solicitudes ajenas, autopromoverse o publicar como organizador. Las revisiones conservan autor, fecha y motivo.

## Google Maps SDK (Android)

El SDK ya está en `pubspec.yaml`. Habilitar Maps SDK for Android en Google Cloud y usar una clave restringida por paquete `pe.trujillo.cultura.trujillo_cultura` y SHA-1 de la firma usada. La clave entra al manifiesto desde `MAPS_API_KEY` o la propiedad Gradle homónima. No incluir claves reales en archivos versionados.

```powershell
$env:MAPS_API_KEY = 'CLAVE_ANDROID_RESTRINGIDA'
flutter run --dart-define-from-file=config/local.json
```

En `local.json`, establecer `MAPS_ENABLED=true`. Sin esto se conserva OpenStreetMap. La integración Google interna de esta etapa se ofrece en Android; web conserva el mapa alternativo y los enlaces externos.

## Routes API (servidor)

Maps SDK y Routes API usan claves distintas y restricciones distintas. Habilitar Routes API y facturación en el proyecto de Google Cloud. La clave de Routes debe restringirse a Routes API; se guarda en Secret Manager y no se compila dentro del APK. Configurar cuotas de Google Cloud. La función limita cada UID a 10 solicitudes por minuto, el área de Trujillo y sus alrededores y los modos WALK/TRANSIT. Configurar TTL de `_routeLimits.expiresAt` para limpiar registros inactivos si se desea.

```sh
cd functions
npm ci
firebase functions:secrets:set GOOGLE_ROUTES_API_KEY --project ID_PROYECTO
firebase deploy --only functions:trama --project ID_PROYECTO
```

Copiar la URL HTTPS devuelta para `computeRoute` en `ROUTES_API_URL` y activar `ROUTES_ENABLED=true`, `MAPS_ENABLED=true` y `FIREBASE_ENABLED=true` en `config/local.json`. Los valores se leen al compilar; reiniciar la app no cambia una compilación previa.

Detalle de evento → Calcular ruta en Trama → elegir a pie/transporte → calcular desde mi ubicación. Muestra distancia, duración y polilínea sobre Google Maps. Se solicita ubicación al calcular; no se rastrea en segundo plano ni se guardan coordenadas en los registros de límites.

El endpoint exige un ID token de Firebase válido. Invitados y modo demo conservan los enlaces externos a Google Maps; el cálculo interno requiere iniciar sesión en Firebase. El transporte público depende de cobertura de Google en la zona; una respuesta sin rutas muestra un mensaje y el enlace externo. Los errores, la falta de permisos y los tiempos de espera no dibujan una ruta inventada.

Las claves y los datos de cada entorno se guardan en archivos locales ignorados por Git. Validar Maps y la selección de cuenta de Google en un teléfono antes de distribuir una compilación.

## Pruebas

```sh
flutter analyze
flutter test
cd functions
npm test
npm run test:rules
```

Las pruebas de reglas usan el emulador y un proyecto `demo-trama`, sin credenciales reales. Requieren Java compatible con Firebase Emulator. No ejecutar pruebas contra Firestore de producción.

Fuentes: [Routes computeRoutes](https://developers.google.com/maps/documentation/routes/reference/rest/v2/TopLevel/computeRoutes), [custom claims](https://firebase.google.com/docs/auth/admin/custom-claims).

## Cuenta de ejecución y acceso con Google

La función requiere el parámetro `TRAMA_RUNTIME_SERVICE_ACCOUNT`, definido en `functions/.env.ID_PROYECTO`. Usar una cuenta de servicio propia para Trama con `roles/datastore.user`; Firebase CLI concede acceso al secreto especificado. La cuenta de compilación necesita `roles/cloudbuild.builds.builder` si no tiene permisos para leer el código y publicar la imagen. El endpoint admite invocación pública a nivel Cloud Run, pero el manejador exige un ID token válido de Firebase antes de acceder al proveedor de rutas.

Para Google Sign-In en Android, activar el proveedor Google de Firebase, registrar el paquete y el SHA-1 de la firma de la APK y descargar de nuevo la configuración Android. Copiar el `client_id` de tipo 3 (cliente web OAuth) a `GOOGLE_WEB_CLIENT_ID` en `config/local.json`. La app usa ese ID con `google_sign_in`; no requiere añadir Google Services Gradle porque inicializa Firebase con opciones explícitas. El botón usa las cuentas existentes y refresca sus permisos al entrar. Cancelar la selección mantiene la pantalla de acceso y cerrar sesión permite cambiar de cuenta. El flujo de correo/contraseña continúa disponible.

El SDK Android lee la clave de Maps de `config/maps.local.properties` (`MAPS_API_KEY=...`), ignorado por Git. Las variables de entorno y propiedades Gradle conservan precedencia. Si una clave de Routes ya pertenece a otro servicio con IPs restringidas, conservarla y usar una clave de servidor independiente para Trama.
