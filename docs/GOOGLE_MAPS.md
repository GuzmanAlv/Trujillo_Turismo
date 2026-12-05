# Activar Google Maps en Trama (Android)

La vista de Google Maps solicita la ubicación al entrar a «Cerca de mí», centra un radio de 5 km y usa marcadores con iconos de categorías culturales. El listado incluye todos los eventos de la categoría, ordenados de menor a mayor distancia, y crea las publicaciones conforme se recorre. Mientras no se active con una clave propia, la app muestra el mapa anterior de OpenStreetMap para conservar una vista funcional en desarrollo. La ruta externa «Cómo llegar» sigue abriendo Google Maps.

## Lo que debe configurar el equipo

1. Crear un proyecto en [Google Cloud Console](https://console.cloud.google.com/), vincular una cuenta de facturación y habilitar **Maps SDK for Android**. Configurar alertas o cuotas de uso en Google Cloud.
2. Crear una clave de API con restricción de aplicación **Android apps**. Agregar el paquete `pe.trujillo.cultura.trujillo_cultura` y la huella SHA-1 del certificado de firma. Restringir la clave a **Maps SDK for Android**.
3. Para el certificado de depuración de la computadora `C:\Users\User`, la huella SHA-1 verificada el 4 de diciembre de 2026 es `0D:3E:D9:3A:78:E8:CE:EB:64:A9:AC:34:61:96:BB:55:32:43:93:75`. La huella cambia si se usa otra computadora o certificado. Para comprobar la del equipo actual en PowerShell:

   ```powershell
   keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android | Select-String 'SHA1:'
   ```

4. En Visual Studio Code, crear `config/maps.local.properties` con una línea `MAPS_API_KEY=TU_CLAVE_RESTRINGIDA` (sin comillas). Este archivo está ignorado por Git. Seleccionar el teléfono como dispositivo y la configuración **Trama · Google Maps + administrador (demo)** en «Ejecutar y depurar», detener la sesión anterior y pulsar **F5**. Esta configuración activa `MAPS_ENABLED=true` y permite entrar como administrador demo con `admin@example.test`.

   Como alternativa, en una terminal PowerShell de Visual Studio Code, definir la clave solo para esa sesión y ejecutar:

   ```powershell
   $env:MAPS_API_KEY = 'TU_CLAVE_RESTRINGIDA'
   flutter run --dart-define=MAPS_ENABLED=true
   ```

   La variable de entorno o el archivo local entran al manifiesto Android durante la compilación mediante `android/app/build.gradle.kts`. No poner la clave en Git ni en `config/demo.example.json`. Al cerrar la terminal, se pierde la variable de sesión.

5. En el teléfono, abrir **Cerca de mí**. Debe verse el mapa de Google con marcadores de eventos. El permiso se solicita al entrar a la sección; sin ubicación disponible aparece una explicación y una opción para reintentar. La sección no mantiene rastreo en segundo plano. Si el mapa queda vacío, revisar facturación, SDK habilitado, restricción de paquete/SHA-1, permiso de red y la clave usada en esa compilación.

El plugin `google_maps_flutter` ya es una dependencia y `AndroidManifest.xml` ya declara `com.google.android.geo.API_KEY`. No hace falta añadir Places API, Geocoding API ni Directions API para mostrar el mapa y los marcadores. Las rutas a pie y transporte público se abren en la aplicación externa de Google Maps.

Los cinco eventos transcritos de flyers tienen marcadores aproximados porque sus flyers no aportan coordenadas exactas. Google Maps mejora el mapa base, pero no corrige esos datos automáticamente. Antes de presentar marcadores como precisos, verificar direcciones y coordenadas de cada lugar.

## Rutas dentro de Trama

La integración de Routes API, el proxy autenticado y la configuración sin claves se describen en [ROLES_Y_RUTAS.md](ROLES_Y_RUTAS.md). Se requiere una clave de servidor independiente de la clave del SDK Android.
