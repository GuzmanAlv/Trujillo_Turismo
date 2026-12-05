# Trama · Cultura que conecta

Aplicación móvil Flutter para centralizar la difusión cultural de Trujillo, Perú. Identidad visual terracota, crema y verde; ilustraciones vectoriales originales inspiradas en danza, cerámica, música y arquitectura de la costa norte. El nombre Trama es provisional.

## Ejecutar la demo
Requiere Flutter 3.44 o compatible con Dart 3.12 y Android SDK (Android 7/API 24 o posterior).

```sh
flutter pub get
flutter run
```
Vista previa en navegador: `flutter run -d chrome`. Compilar Android: `flutter build apk --debug`. El APK se genera en `build/app/outputs/flutter-apk/app-debug.apk`. La configuración de release todavía usa firma de desarrollo; configurar firma propia antes de publicar.

Para una APK de demostración más ligera en teléfonos ARM de 64 bits: `flutter build apk --release --target-platform android-arm64`. El resultado está en `build/app/outputs/flutter-apk/app-release.apk`. Las portadas locales usan WebP para reducir el tamaño de descarga; esta optimización por sí sola no demuestra una reducción del consumo de batería, que debe medirse en el dispositivo.

La demo funciona sin Firebase ni clave Maps. Incluye eventos ficticios identificados como tales y once funciones o actividades transcritas de flyers proporcionados por el usuario: cinco municipales, dos funciones de *El Cascanueces*, dos actividades de Huacas de Moche y dos días de la Feria del Disco de Vinilo. Los cinco municipales figuran como «Ingreso libre» por información proporcionada por el usuario; sus flyers no indican el precio. Los marcadores son aproximados. No hay importación de publicaciones reales de Facebook o Instagram ni verificación automática de cambios.

## Funcionalidades

- Catálogo demo de 18 eventos ficticios más 11 funciones o actividades procedentes de flyers: lectura, música, adiestramiento canino, cerámica, karate, ballet, lettering y vinilos. Las portadas referenciales están incluidas como recursos locales; el mapa necesita internet.

- Inicio con ilustración generada de Trujillo y formulario de correo y contraseña. Incluye ingreso, registro con nombre y confirmación de contraseña y exploración como invitado. Incluye «Continuar con Google» en Android cuando Firebase y el cliente OAuth están configurados; no incluye recuperación de contraseña. Las sesiones existentes abren directamente el catálogo.
- Los invitados pueden buscar eventos, consultar detalles y cómo llegar. Agenda, calendario personal, me gusta, recordatorios, intereses y borradores requieren acceso. Un guardado iniciado como invitado continúa después del acceso y de la selección inicial de intereses. Los datos personales siguen siendo locales al dispositivo, sin sincronización por cuenta.
- Feed vertical con categorías, búsqueda sin distinción de tildes, fecha, eventos próximos y entrada libre; detalle, origen y compartir información mediante el menú del sistema.
- Recomendaciones locales y explicables: 2 puntos por categoría de interés y 1 por categoría de un evento marcado como me gusta. Desempate cronológico.
- Favoritos y calendario mensual con indicadores; navegación por meses y filtro por día.
- Las fichas de eventos terminados muestran «Evento finalizado» en la portada y un aviso en el detalle. Ya no permiten guardarlos ni programar nuevos recordatorios; los que se guardaron antes siguen visibles en Mi agenda. Se usa la hora de cierre cuando está disponible y, si no, el fin del día del evento.
- Intereses, agenda, reacciones y borradores persistidos localmente. Las cuentas demo separan sus planes y preferencias en el mismo dispositivo; no se sincronizan entre dispositivos. Cerrar sesión cancela sus recordatorios locales.
- Imagen de perfil editable: seis avatares ilustrados o una foto elegida de la galería. La elección se guarda por cuenta en este dispositivo; la foto se reduce al seleccionarla y no se sube a un servidor.
- Dos preferencias de recordatorios en Perfil: un día antes y una hora antes. Se aplican automáticamente a los eventos guardados en Mi agenda, incluidos los que se guarden después de activar la preferencia. Se solicita permiso al activarlas; se usa programación inexacta compatible con ahorro de batería. Quitar un evento de la agenda cancela sus avisos. Reinicio contemplado en el manifiesto. Deben verificarse en un dispositivo real.
- Ubicación automática al entrar en «Cerca de mí», mapa del radio de 5 km y publicaciones ordenadas de menor a mayor distancia, incluidas las que están más lejos al desplazarse. Al solicitar la ubicación desde el encabezado o entrar al mapa, se usa el mismo permiso de Android y se intenta identificar el distrito con la geocodificación del dispositivo. El último distrito se guarda localmente y también se puede escribir manualmente si no se reconoce. La app no envía avisos al caminar cerca de un lugar ni rastrea la ubicación en segundo plano.
- Mapa real e interactivo de OpenStreetMap/Google Maps con iconos por categoría cultural y radio de 5 km. Requiere internet; los eventos y sus coordenadas siguen siendo ilustrativos. Enlaces externos de rutas a pie y transporte público.
- Registro e ingreso demo con correo y contraseña de prueba, guardados solo en el teléfono. La contraseña no se almacena como texto: se guarda un hash SHA-256 con sal aleatoria para esta demostración local; no sustituye la autenticación de producción. Firebase Authentication con correo/contraseña sigue preparado para activación.
- Organizadores: solicitudes, borradores editables y envío a revisión. Administradores: aprobación/rechazo de organizadores y publicación/rechazo de eventos. Demo local y Firestore con permisos. No se cobran promociones.

## Estructura

- `lib/src/event.dart`: modelo, datos ilustrativos, filtros y ranking.
- `lib/src/state.dart`: estado, persistencia, login y catálogo Firebase opcional.
- `lib/src/storage.dart`: interfaz de almacenamiento y adaptador SharedPreferences.
- `lib/src/services.dart`: recordatorios Android y avisos locales.
- `lib/src/app.dart`: navegación, feed, detalle y calendario.
- `lib/src/map_view.dart`: mapa ilustrativo/Google Maps y cercanía.
- `lib/src/profile.dart`: intereses, acceso y borradores de organizadores.
- `lib/src/design.dart`: tema e ilustraciones originales sin dependencias de imágenes remotas.
- `test/`: filtros, ranking, geodistancia, persistencia y recorridos de interfaz móvil.

## Conectar Firebase después

1. Crear o seleccionar un proyecto; registrar Android con application ID `pe.trujillo.cultura.trujillo_cultura`.
2. Activar Authentication > Email/Password y crear Firestore.
3. Copiar `config/demo.example.json` a `config/local.json` (ignorado por Git). Completar API key, app ID, sender ID y project ID del proyecto Firebase y establecer `FIREBASE_ENABLED` en `true`.
4. Ejecutar `flutter run --dart-define-from-file=config/local.json`.
5. Revisar y desplegar `firestore.rules` con Firebase CLI en el proyecto correcto. No se despliega automáticamente. El catálogo público permite leer eventos publicados. Las solicitudes y borradores se aíslan por UID; la aprobación y publicación requieren la custom claim admin. Ver docs/ROLES_Y_RUTAS.md para asignar el primer administrador.

La inicialización usa `FirebaseOptions` explícitas. No requiere `google-services.json` para estos servicios mientras se suministren todas las opciones. No añadir credenciales de administrador ni cuentas de servicio al cliente.

El catálogo incluido en la app no depende de la cuenta usada para iniciar sesión. Si Firestore todavía no tiene eventos publicados, se muestra el catálogo local de flyers y eventos de muestra. Cuando hay publicaciones en Firestore, se muestran esas publicaciones junto con los flyers locales; los eventos ficticios de muestra se ocultan. Publicaciones remotas con el mismo ID actualizan la ficha local.

Colección `events`, un documento por evento:

```json
{
  "title": "Nombre del evento",
  "category": "Danza",
  "venue": "Lugar y dirección",
  "organizer": "Institución organizadora",
  "description": "Programa, público y condiciones",
  "start": "2026-11-01T18:00:00-05:00",
  "latitude": -8.1116,
  "longitude": -79.0287,
  "price": 0,
  "art": 0,
  "source": "Publicación del organizador",
  "sourceUrl": "https://example.org/evento",
  "published": true
}
```

`start` es una cadena ISO 8601 con zona horaria; `price` es numérico. Categorías admitidas: Danza, Música, Arte, Gastronomía, Teatro y Patrimonio. `art` selecciona ilustración 0–5. La carga actual es una consulta del catálogo publicado; añadir paginación, caché remota y validación de esquema antes de un catálogo grande.

## Mapa de eventos

La vista «Cerca de mí» ya puede usar Google Maps en Android con `MAPS_ENABLED=true` y una clave propia de Maps SDK for Android. Mantiene filtros de categoría, marcadores culturales y ubicación automática al entrar; las publicaciones se cargan visualmente al desplazarse, ordenadas por distancia. La [guía de activación](docs/GOOGLE_MAPS.md) indica la configuración de Google Cloud, la clave restringida y el comando de ejecución. Sin esa configuración, la vista mantiene temporalmente el mapa de OpenStreetMap con atribución visible. Los marcadores de los eventos procedentes de flyers son aproximados.

## Siguientes etapas

1. Ampliar el panel editorial ya implementado con edición/retirada de eventos publicados y auditoría navegable; deduplicación por URL/organizador/fecha. Las APIs de Meta requieren su propia autorización y alcance; no hay scraper implementado ni extracción automática prometida.
2. Sincronizar favoritos, intereses y agenda por UID; aislar preferencias por cuenta, añadir recuperación de contraseña, eliminación de cuenta y política de privacidad.
3. Validar recordatorios en dispositivos reales, cancelaciones y cambios de fecha; Firebase Cloud Messaging para avisos de nuevos eventos. Geofencing sería un módulo separado con permisos y consentimiento específicos.
4. Organizaciones verificadas, moderación, promoción marcada como patrocinada, límites presupuestarios y pagos. El ranking orgánico actual no incluye publicidad.
5. Ampliar las pruebas de reglas existentes con emuladores, añadir paginación y revisar cuotas antes de producción. iOS requiere generar la plataforma y configurar firma/permisos en macOS; este entregable genera Android y una vista previa web.

## Verificación

```sh
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug
```

No confundir una compilación correcta con una prueba real de credenciales, permisos o notificaciones del dispositivo.

## Documentación de integración

- [Firebase para Flutter](https://firebase.google.com/docs/flutter/setup)
- [Google Maps para Flutter](https://pub.dev/packages/google_maps_flutter)
- [Persistencia local](https://pub.dev/packages/shared_preferences)
- [Notificaciones locales, versión utilizada](https://pub.dev/packages/flutter_local_notifications/versions/19.5.0)

## Roles y Routes API

Implementación y configuración sin claves en [docs/ROLES_Y_RUTAS.md](docs/ROLES_Y_RUTAS.md). Incluye asignación del administrador, reglas de Firestore, Maps SDK Android y proxy autenticado de Google Routes API. Las integraciones permanecen desactivadas hasta configurar y desplegar el proyecto.
