# Activar Google Maps en Trama (Android)

La vista de Google Maps ya está conectada a los filtros, marcadores, selección de eventos y botón «Usar mi ubicación». Mientras no se active con una clave propia, la app muestra el mapa anterior de OpenStreetMap para conservar una vista funcional en desarrollo. La ruta externa «Cómo llegar» sigue abriendo Google Maps.

## Lo que debe configurar el equipo

1. Crear un proyecto en [Google Cloud Console](https://console.cloud.google.com/), vincular una cuenta de facturación y habilitar **Maps SDK for Android**. Configurar alertas o cuotas de uso en Google Cloud.
2. Crear una clave de API con restricción de aplicación **Android apps**. Agregar el paquete `pe.trujillo.cultura.trujillo_cultura` y la huella SHA-1 del certificado de firma. Restringir la clave a **Maps SDK for Android**.
3. Para el certificado de desarrollo de este equipo, la huella SHA-1 es `2E:91:64:D1:64:9C:21:8E:7B:0F:F1:72:85:84:55:EC:96:BA:92:73` (obtenida de `C:\Users\PC\.android\debug.keystore`). Si se firma la app con otro certificado, agregar también la huella de ese certificado. Puede verificarse con `cd android; .\gradlew signingReport`.
4. En una terminal PowerShell de Visual Studio Code, definir la clave solo para esa sesión y ejecutar:

   ```powershell
   $env:MAPS_API_KEY = 'TU_CLAVE_RESTRINGIDA'
   flutter run --dart-define=MAPS_ENABLED=true
   ```

   La variable de entorno entra al manifiesto Android durante la compilación mediante `android/app/build.gradle.kts`. No poner la clave en Git ni en `config/demo.example.json`. Al cerrar la terminal, se pierde la variable de sesión.

5. En el teléfono, abrir **Cerca de mí**. Debe verse el mapa de Google con marcadores de eventos. «Usar mi ubicación» solicita ubicación solo al pulsarlo. Si el mapa queda vacío, revisar facturación, SDK habilitado, restricción de paquete/SHA-1, permiso de red y la clave usada en esa compilación.

El plugin `google_maps_flutter` ya es una dependencia y `AndroidManifest.xml` ya declara `com.google.android.geo.API_KEY`. No hace falta añadir Places API, Geocoding API ni Directions API para mostrar el mapa y los marcadores. Las rutas a pie y transporte público se abren en la aplicación externa de Google Maps.

Los cinco eventos transcritos de flyers tienen marcadores aproximados porque sus flyers no aportan coordenadas exactas. Google Maps mejora el mapa base, pero no corrige esos datos automáticamente. Antes de presentar marcadores como precisos, verificar direcciones y coordenadas de cada lugar.

## Rutas dentro de Trama

La integración de Routes API, el proxy autenticado y la configuración sin claves se describen en [ROLES_Y_RUTAS.md](ROLES_Y_RUTAS.md). Se requiere una clave de servidor independiente de la clave del SDK Android.
