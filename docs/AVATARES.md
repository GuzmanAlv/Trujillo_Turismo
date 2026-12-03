# Avatares del perfil

La hoja original aprobada para la app está en `avatars-source.png`. Sus seis retratos se recortaron de forma determinista y se guardaron como WebP de 256 × 256 píxeles en `assets/images/avatars/`. El total de los seis archivos es aproximadamente 79 KB. El fondo de cada retrato está dentro del círculo; la interfaz vuelve a recortarlo al mostrarlo.

Orden: chica con rizos, chico sonriente, chica con lentes, chico con barba, chica con moño y chico con ondas. Son ilustraciones ficticias; no representan a usuarios reales.

Generación: herramienta integrada ImageGen. El prompt final solicitó conservar la cuadrícula de seis retratos y los primeros cinco personajes, y cambiar solo el retrato inferior derecho por un chico joven con cabello corto, sin aretes, manteniendo el estilo de caricatura, los colores y los fondos circulares. No se usó el modo CLI.

En el perfil, tocar el círculo o «Cambiar foto o avatar» abre el selector. La elección se guarda por cuenta en el dispositivo. La foto elegida de la galería se reduce a un máximo de 640 × 640 píxeles y se guarda en el directorio privado de la app.
