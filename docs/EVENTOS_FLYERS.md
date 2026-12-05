# Eventos incorporados desde flyers

Los cinco flyers fueron proporcionados por el usuario el 2 de diciembre de 2026. El flyer del festival de karate indica 2026; los otros cuatro no muestran el año, que se interpretó como 2026 porque sus días de la semana coinciden con ese calendario. Los flyers originales se conservan en `docs/flyers/`. La app usa portadas ilustrativas creadas a partir de los temas de los flyers, sin textos ni logos; no son fotografías documentales de los eventos. El 3 de diciembre el usuario indicó que todos los eventos de la MPT son gratuitos, por lo que estos cinco se muestran como «Ingreso libre». Los flyers no indican el precio. La app no afirma haber verificado cambios posteriores con la municipalidad.

| Evento | Fecha y hora | Lugar del flyer | Dato pendiente | Publicación |
| --- | --- | --- | --- | --- |
| Clausura de talleres de lectura, comprensión lectora y oratoria | 5 dic, 9:00 a. m. | Biblioteca Municipal, Piscina Gildemeister, 2.º piso | Condiciones de ingreso | [Facebook](https://www.facebook.com/share/p/18UycA8yLz/) |
| Clausura del Taller de Música | 4 dic, 7:30 p. m. | Biblioteca Municipal, Piscina Gildemeister, 3.er piso | Condiciones de ingreso | [Facebook](https://www.facebook.com/share/p/1AGW4yxcgN/) |
| Taller de Adiestramiento Canino | 4 dic, 3:00 p. m. | Parque Divino Maestro | Dirección precisa y requisitos | [Facebook](https://www.facebook.com/share/p/14vkrZ16gCZ/) |
| Diseño e Innovación en Cerámica con Identidad Cultural | 7 dic, 9:00 a. m. a 1:00 p. m. | CECAT Trujillo | Enlace de inscripción anunciado como adjunto, pero no proporcionado; dirección precisa | [Facebook](https://www.facebook.com/share/p/19yUtNfbdw/) |
| Festival Municipal de Karate 2026 | 5 dic, 8:00 a. m. a 1:00 p. m. | Piscina Gildemeister | Condiciones de ingreso | Pendiente |

## Flyers adicionales

El 4 de diciembre de 2026 se recibieron dos versiones del flyer de *El Cascanueces* y los flyers de *Taller de Lettering*, *Tiempo de Vinilos* y la *XIX Feria del Disco de Vinilo*. El ballet tiene dos funciones y la feria dura dos días, por lo que cada uno ocupa dos entradas de la agenda. En los flyers de Huacas de Moche solo figura «sábado 05 de diciembre»; se interpretó como 2026 porque ese día fue sábado. El usuario indicó después que el taller de lettering y *Tiempo de Vinilos* son de ingreso libre; sus flyers no indican el precio. Las portadas son recreaciones editoriales de la imagen referencial de los flyers, no fotografías documentales.

| Evento | Fecha y hora | Lugar | Precio y condiciones |
| --- | --- | --- | --- |
| El Cascanueces · sábado | 19 dic 2026, 7:00 p. m. | Gran Teatro Víctor Raúl Lozano Ibáñez, UPAO | Desde S/ 45; VIP S/ 60. [Publicación original](https://www.instagram.com/p/Df7cq6LOcEq/). |
| El Cascanueces · domingo | 20 dic 2026, 6:00 p. m. | Gran Teatro Víctor Raúl Lozano Ibáñez, UPAO | Desde S/ 45; VIP S/ 60. [Publicación original](https://www.instagram.com/p/Df7cq6LOcEq/). |
| Taller de Lettering con Nicoll Ortiz | 5 dic 2026, 3:00 p. m. | Museo Santiago Uceda Castillo, Moche | Ingreso libre según el usuario; para 13 a 17 años; cupos limitados. Inscripción en el enlace de la biografía del organizador. [Publicación original](https://www.instagram.com/p/DgMFpcFM-Sn/). |
| Tiempo de Vinilos con DJ Cactus | 5 dic 2026, 3:00 a 8:00 p. m. | Museo Santiago Uceda Castillo, Moche | Ingreso libre según el usuario; requisitos no informados. [Publicación original](https://www.instagram.com/p/DgYyFviInJG/). |
| XIX Feria del Disco de Vinilo · viernes | 11 dic 2026, 10:00 a. m. a 8:00 p. m. | Alianza Francesa, Jr. San Martín 858 | Entrada libre. |
| XIX Feria del Disco de Vinilo · sábado | 12 dic 2026, 10:00 a. m. a 8:00 p. m. | Alianza Francesa, Jr. San Martín 858 | Entrada libre. |

La [web del Gran Teatro](https://upao.info/teatro/nosotros) confirma su dirección en Prolongación Av. César Vallejo, urbanización Monserrate. La [web de Huacas de Moche](https://huacasdemoche.pe/visitanos/) sitúa el museo en Campiña de Moche s/n. La [Alianza Francesa](https://aftrujillo.org.pe/contacto/) confirma Jr. San Martín 858. Los flyers originales se conservan en `docs/flyers/`; no se proporcionó un enlace directo de venta. La publicación del taller indica que la inscripción está en la biografía del organizador.

Los marcadores de todos estos eventos en el mapa son aproximados. La ruta externa busca el nombre del lugar, no toma el marcador como coordenada de entrada. Antes de asistir, el usuario debe confirmar el lugar exacto, la vigencia del evento y cualquier requisito con el organizador.

## Simulación con Firebase activo

Los afiches se incluyen en el paquete de la app; no se cargan automáticamente a Firestore al hacer pull. Para verlos junto con los eventos publicados de Firebase, establecer `"INCLUDE_BUNDLED_FLYERS": "true"` en `config/local.json` y reiniciar con `flutter run --dart-define-from-file=config/local.json`. El valor predeterminado es `true` para conservar los afiches al entrar con Google. Si Firebase no tiene publicaciones, se muestra el catálogo incluido de demostración; cuando tiene publicaciones, se conservan los afiches y se omiten los eventos ficticios. Para consultar exclusivamente Firestore en producción, establecer `"INCLUDE_BUNDLED_FLYERS": "false"`. Si un evento publicado tiene el mismo ID, prevalecen sus datos y no se duplica. Los filtros de fecha, categoría y búsqueda siguen aplicándose; «Solo próximos» puede ocultar eventos que ya comenzaron.
