import 'dart:math';

const categories = [
  'Danza',
  'Música',
  'Arte',
  'Gastronomía',
  'Teatro',
  'Patrimonio',
  'Educación',
  'Mascotas',
  'Deportes',
];
const months = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];
String shortDate(DateTime d) => '${d.day} ${months[d.month - 1]}';
String hour(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class CulturalEvent {
  final String id,
      title,
      category,
      venue,
      organizer,
      description,
      source,
      sourceUrl;
  final String? imageAsset, imageBase64;
  final DateTime? updatedAt;
  final DateTime? endsAt;
  final DateTime start;
  final double latitude, longitude, price;
  final int art;
  final bool priceKnown, startingPrice, illustrative, approximateLocation;
  const CulturalEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.venue,
    required this.organizer,
    required this.description,
    required this.start,
    this.endsAt,
    required this.latitude,
    required this.longitude,
    required this.price,
    this.art = 0,
    this.imageAsset,
    this.imageBase64,
    this.source = 'Agenda de muestra',
    this.sourceUrl = '',
    this.updatedAt,
    this.priceKnown = true,
    this.startingPrice = false,
    this.illustrative = false,
    this.approximateLocation = false,
  });
  String get priceLabel => !priceKnown
      ? 'Precio no informado'
      : price == 0
      ? 'Ingreso libre'
      : '${startingPrice ? 'Desde ' : ''}S/ ${price.toStringAsFixed(0)}';
  bool hasFinishedAt(DateTime now) =>
      !now.isBefore(endsAt ?? DateTime(start.year, start.month, start.day + 1));
  double distanceFrom(double lat, double lng) {
    const r = pi / 180;
    final a =
        pow(sin((latitude - lat) * r / 2), 2) +
        cos(lat * r) *
            cos(latitude * r) *
            pow(sin((longitude - lng) * r / 2), 2);
    return 6371 * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  factory CulturalEvent.fromJson(String id, Map<String, dynamic> j) =>
      CulturalEvent(
        id: id,
        title: j['title'] as String,
        category: j['category'] as String,
        venue: j['venue'] as String,
        organizer: j['organizer'] as String,
        description: j['description'] as String,
        start: DateTime.parse(j['start'] as String).toLocal(),
        endsAt: DateTime.tryParse(j['endsAt'] as String? ?? '')?.toLocal(),
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        price: (j['price'] as num).toDouble(),
        art: (j['art'] as num?)?.toInt() ?? 0,
        imageAsset: j['imageAsset'] as String?,
        imageBase64: j['imageBase64'] as String?,
        source: j['source'] as String? ?? 'Organizador',
        sourceUrl: j['sourceUrl'] as String? ?? '',
        updatedAt: DateTime.tryParse(
          j['updatedAt'] as String? ?? '',
        )?.toLocal(),
        priceKnown: j['priceKnown'] as bool? ?? true,
        startingPrice: j['startingPrice'] as bool? ?? false,
        approximateLocation: j['approximateLocation'] as bool? ?? false,
      );
}

List<CulturalEvent> demoEvents(DateTime anchor) {
  final day = DateTime(anchor.year, anchor.month, anchor.day);
  final rows = [
    [
      'marinera',
      'La marinera\nnos encuentra',
      'Danza',
      'Plaza de Armas · Centro histórico',
      'Colectivo Raíces',
      1,
      18,
      0,
      -8.1116,
      -79.0287,
      0,
    ],
    [
      'jazz',
      'Atardecer con\nsabor a jazz',
      'Música',
      'Paseo de las Aguas · Víctor Larco',
      'Sesiones del Norte',
      2,
      19,
      25,
      -8.1324,
      -79.0454,
      1,
    ],
    [
      'barro',
      'Historias hechas\nde barro',
      'Arte',
      'Casa de la Emancipación · Centro',
      'Taller Tierra Viva',
      3,
      16,
      0,
      -8.1099,
      -79.0264,
      2,
    ],
    [
      'sabores',
      'Sabores de\nnuestra tierra',
      'Gastronomía',
      'Huanchaco · Malecón',
      'Mesa Norteña',
      4,
      12,
      15,
      -8.0805,
      -79.1204,
      3,
    ],
    [
      'teatro',
      'Una noche\nentre historias',
      'Teatro',
      'Teatro Municipal · Centro',
      'Escena Trujillo',
      5,
      19,
      20,
      -8.1109,
      -79.0302,
      4,
    ],
    [
      'chan',
      'Huellas del\nreino Chimú',
      'Patrimonio',
      'Chan Chan · Huanchaco',
      'Memoria del Norte',
      6,
      10,
      0,
      -8.1037,
      -79.0747,
      5,
    ],
    [
      'musica',
      'El norte\nsuena bonito',
      'Música',
      'Plazuela El Recreo · Centro',
      'Encuentro Cultural',
      8,
      17,
      0,
      -8.1054,
      -79.0241,
      1,
    ],
    [
      'danza',
      'Pasos que\ncuentan historias',
      'Danza',
      'Casa de la Identidad · Centro',
      'Colectivo Raíces',
      10,
      16,
      10,
      -8.1123,
      -79.0293,
      0,
    ],
    [
      "acuarela",
      "Trujillo en\nacuarelas",
      "Arte",
      "Casa de la Emancipación · Centro",
      "Atelier de la Ciudad",
      4,
      10,
      35,
      -8.1099,
      -79.0264,
      2,
    ],
    [
      "ceviche",
      "Ceviche con\nsabor a mar",
      "Gastronomía",
      "Huanchaco · Taller de cocina",
      "Cocina del Pacífico",
      6,
      13,
      45,
      -8.0805,
      -79.1204,
      3,
    ],
    [
      "titeres",
      "Pequeñas historias,\ngrandes aventuras",
      "Teatro",
      "Casa de la Identidad · Centro",
      "La Maleta de los Títeres",
      7,
      11,
      0,
      -8.1123,
      -79.0293,
      4,
    ],
    [
      "balcones",
      "Entre balcones\ny casonas",
      "Patrimonio",
      "Plaza de Armas · Punto de encuentro",
      "Caminantes del Centro",
      9,
      9,
      0,
      -8.1116,
      -79.0287,
      5,
    ],
    [
      "fotografia",
      "Miradas de\nla costa norte",
      "Arte",
      "Casa de la Identidad · Centro",
      "Colectivo Enfoque Norte",
      11,
      17,
      0,
      -8.1123,
      -79.0293,
      2,
    ],
    [
      "cajon",
      "El pulso\ndel cajón",
      "Música",
      "Centro cultural · Víctor Larco",
      "Ritmo y Madera",
      12,
      16,
      20,
      -8.1324,
      -79.0454,
      1,
    ],
    [
      "pan",
      "Pan, tradición\ny manos a la masa",
      "Gastronomía",
      "Taller gastronómico · Centro",
      "Horno de Barrio",
      14,
      10,
      30,
      -8.1088,
      -79.0274,
      3,
    ],
    [
      "huacas",
      "Colores de\nla cultura Moche",
      "Patrimonio",
      "Huaca de la Luna · Moche",
      "Rutas de la Memoria",
      16,
      9,
      25,
      -8.1355,
      -78.9908,
      5,
    ],
    [
      "impro",
      "Una noche\nsin guion",
      "Teatro",
      "Sala cultural · Centro histórico",
      "Impro Norte",
      19,
      20,
      18,
      -8.1109,
      -79.0302,
      4,
    ],
    [
      "festejo",
      "Ritmo que\nse celebra",
      "Danza",
      "Patio cultural · Centro",
      "Movimiento y Raíz",
      22,
      18,
      0,
      -8.1054,
      -79.0241,
      0,
    ],
  ];
  final descriptions = <String, String>{
    "marinera":
        "Exhibición de marinera norteña con parejas invitadas y una breve introducción a sus pasos, vestuario y pañuelos. Una propuesta abierta para disfrutar en familia.",
    "jazz":
        "Una sesión íntima de saxofón, contrabajo y batería al atardecer. El programa de muestra combina estándares de jazz con ritmos de la costa peruana.",
    "barro":
        "Acércate al proceso de modelado de una pieza de cerámica: preparación del barro, formas y acabados inspirados en la tradición del norte. Incluye una demostración artesanal.",
    "sabores":
        "Recorre una feria de cocina norteña con propuestas de arroz con pato, shámbar y sabores del litoral. El precio de muestra corresponde al acceso; las degustaciones se presentan por separado.",
    "teatro":
        "Una puesta en escena sobre los recuerdos y encuentros de un barrio trujillano. El recorrido teatral combina música, personajes y una conversación final con el elenco.",
    "chan":
        "Recorrido interpretativo por la arquitectura de adobe y los relieves del mundo Chimú. Lleva agua, sombrero y calzado cómodo para una visita diurna.",
    "musica":
        "Un encuentro al aire libre con guitarra, cajón y repertorio de la costa norte. Una tarde para escuchar nuevas voces y compartir música en la plazuela.",
    "danza":
        "Taller introductorio de marinera para practicar postura, coordinación y pasos básicos. No necesitas experiencia previa; se recomienda ropa cómoda y un pañuelo.",
    "acuarela":
        "Pinta una escena del centro histórico mientras aprendes a mezclar colores y trabajar transparencias. La propuesta incluye papel, pinceles y materiales de práctica.",
    "ceviche":
        "Demostración participativa de preparación y presentación de ceviche, con ingredientes del litoral peruano. Aprende sobre cortes, equilibrio de sabores y acompañamientos.",
    "titeres":
        "Una función de títeres con personajes hechos a mano y pequeñas aventuras para público familiar. Al terminar, descubre cómo cobran vida detrás del teatrín.",
    "balcones":
        "Caminata para reconocer balcones, fachadas y detalles de las casonas del centro histórico. Incluye paradas para observar y fotografiar la arquitectura desde la vía pública.",
    "fotografia":
        "Exposición de fotografía sobre el mar, los oficios y la vida cotidiana del norte. Recorre la muestra y conversa sobre las historias que hay detrás de cada imagen.",
    "cajon":
        "Explora los golpes básicos del cajón peruano y practica patrones en grupo. Una sesión de iniciación centrada en escuchar, coordinar y crear ritmo juntos.",
    "pan":
        "Taller de amasado y horneado inspirado en la panadería tradicional del norte. Conoce los ingredientes, los tiempos de reposo y los gestos de un oficio cotidiano.",
    "huacas":
        "Visita interpretativa dedicada a los murales, colores y expresiones del mundo Moche. Se propone una observación respetuosa del patrimonio y de sus espacios protegidos.",
    "impro":
        "El público propone situaciones y el elenco las transforma en escenas improvisadas. Una noche de humor y creatividad donde cada historia se construye en el momento.",
    "festejo":
        "Presentación de festejo y percusión afroperuana con una breve introducción participativa al ritmo. Un encuentro para celebrar movimiento, música y memoria cultural.",
  };
  return rows
      .map(
        (r) => CulturalEvent(
          id: r[0] as String,
          title: r[1] as String,
          category: r[2] as String,
          venue: r[3] as String,
          organizer: r[4] as String,
          start: day.add(Duration(days: r[5] as int, hours: r[6] as int)),
          price: (r[7] as num).toDouble(),
          illustrative: true,
          latitude: r[8] as double,
          longitude: r[9] as double,
          art: r[10] as int,
          imageAsset: 'assets/images/events/${r[0]}.webp',
          description:
              '${descriptions[r[0]]}\n\nEvento ficticio creado para explorar la aplicación. La fecha, el organizador, el precio y el programa son ilustrativos; no constituyen una convocatoria real. Imagen ilustrativa generada para esta muestra.',
        ),
      )
      .toList();
}

List<CulturalEvent> flyerEvents() => [
  CulturalEvent(
    id: 'clausura-lectura-2026',
    title: 'Clausura de Talleres de Lectura',
    category: 'Educación',
    venue: 'Biblioteca Municipal de Trujillo · Piscina Gildemeister, 2.º piso',
    organizer: 'Gerencia de Educación, Cultura, Juventud y Deportes · MPT',
    description:
        'Clausura de los talleres de Aprendiendo a leer, Comprensión lectora y Oratoria. El flyer no indica requisitos de ingreso.',
    start: DateTime(2026, 12, 5, 9),
    latitude: -8.11698,
    longitude: -79.02419,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/clausura-lectura-cover.webp',
    source:
        'Flyer de la Municipalidad Provincial de Trujillo; ingreso libre informado por el usuario',
    sourceUrl: 'https://www.facebook.com/share/p/18UycA8yLz/',
  ),
  CulturalEvent(
    id: 'clausura-musica-2026',
    title: 'Clausura del Taller de Música',
    category: 'Música',
    venue: 'Biblioteca Municipal de Trujillo · Piscina Gildemeister, 3.er piso',
    organizer: 'Gerencia de Educación, Cultura, Juventud y Deportes · MPT',
    description:
        'Presentación de clausura del Taller de Música. El flyer no indica requisitos de ingreso.',
    start: DateTime(2026, 12, 4, 19, 30),
    latitude: -8.11698,
    longitude: -79.02419,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/clausura-musica-cover.webp',
    source:
        'Flyer de la Municipalidad Provincial de Trujillo; ingreso libre informado por el usuario',
    sourceUrl: 'https://www.facebook.com/share/p/1AGW4yxcgN/',
  ),
  CulturalEvent(
    id: 'adiestramiento-canino-2026',
    title: 'Taller de Adiestramiento Canino',
    category: 'Mascotas',
    venue: 'Parque Divino Maestro · Trujillo',
    organizer: 'Municipalidad Provincial de Trujillo',
    description:
        'Taller de adiestramiento canino anunciado para el viernes 4 de diciembre a las 3:00 p. m. El flyer no indica requisitos ni dirección precisa del parque.',
    start: DateTime(2026, 12, 4, 15),
    latitude: -8.097006,
    longitude: -79.0272476,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/adiestramiento-canino-cover.webp',
    source:
        'Flyer de la Municipalidad Provincial de Trujillo; ingreso libre informado por el usuario',
    sourceUrl: 'https://www.facebook.com/share/p/14vkrZ16gCZ/',
  ),
  CulturalEvent(
    id: 'ceramica-cultural-2026',
    title: 'Diseño e Innovación en Cerámica con Identidad Cultural',
    category: 'Arte',
    venue: 'CECAT Marcial Acharán · Av. América Sur 2490, Trujillo',
    organizer: 'Subgerencia de Desarrollo Empresarial y Turismo · MPT',
    description:
        'Taller dirigido a artesanos de la provincia de Trujillo, de 9:00 a. m. a 1:00 p. m. El flyer pide inscripción mediante un enlace adjunto que no se incluyó en el material recibido.',
    start: DateTime(2026, 12, 7, 9),
    endsAt: DateTime(2026, 12, 7, 13),
    latitude: -8.1239538,
    longitude: -79.0255891,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/ceramica-cultural-cover.webp',
    source:
        'Flyer de la Municipalidad Provincial de Trujillo; ingreso libre informado por el usuario',
    sourceUrl: 'https://www.facebook.com/share/p/19yUtNfbdw/',
  ),
  CulturalEvent(
    id: 'festival-karate-2026',
    title: 'Festival Municipal de Karate 2026',
    category: 'Deportes',
    venue: 'Piscina Gildemeister · Trujillo',
    organizer: 'Subgerencia de Juventud y Deportes · MPT',
    description:
        'Festival municipal de karate el sábado 5 de diciembre de 8:00 a. m. a 1:00 p. m. El flyer no indica requisitos de ingreso.',
    start: DateTime(2026, 12, 5, 8),
    endsAt: DateTime(2026, 12, 5, 13),
    latitude: -8.11698,
    longitude: -79.02419,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/festival-karate-cover.webp',
    source:
        'Flyer de la Municipalidad Provincial de Trujillo; ingreso libre informado por el usuario',
  ),
  CulturalEvent(
    id: 'cascanueces-sabado-2026',
    title: 'El Cascanueces · función del sábado',
    category: 'Danza',
    venue: 'Gran Teatro Víctor Raúl Lozano Ibáñez · UPAO, Monserrate',
    organizer:
        'Compañía de Ballet de Trujillo y Orquesta Sinfónica de Trujillo',
    description:
        'Ballet El Cascanueces con la Compañía de Ballet de Trujillo y la Orquesta Sinfónica de Trujillo. Dirección: Amelia Vargas y Espartaco Lavalle. Entradas en Joinnus. Platea y mezanines: S/ 45; VIP: S/ 60. Consulta disponibilidad antes de asistir.',
    start: DateTime(2026, 12, 19, 19),
    latitude: -8.1273974723559,
    longitude: -79.031044850309,
    price: 45,
    startingPrice: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/cascanueces-cover.webp',
    source: 'Flyers de El Cascanueces proporcionados por el usuario',
    sourceUrl: 'https://www.instagram.com/p/Df7cq6LOcEq/',
  ),
  CulturalEvent(
    id: 'cascanueces-domingo-2026',
    title: 'El Cascanueces · función del domingo',
    category: 'Danza',
    venue: 'Gran Teatro Víctor Raúl Lozano Ibáñez · UPAO, Monserrate',
    organizer:
        'Compañía de Ballet de Trujillo y Orquesta Sinfónica de Trujillo',
    description:
        'Ballet El Cascanueces con la Compañía de Ballet de Trujillo y la Orquesta Sinfónica de Trujillo. Dirección: Amelia Vargas y Espartaco Lavalle. Entradas en Joinnus. Platea y mezanines: S/ 45; VIP: S/ 60. Consulta disponibilidad antes de asistir.',
    start: DateTime(2026, 12, 20, 18),
    latitude: -8.1273974723559,
    longitude: -79.031044850309,
    price: 45,
    startingPrice: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/cascanueces-cover.webp',
    source: 'Flyers de El Cascanueces proporcionados por el usuario',
    sourceUrl: 'https://www.instagram.com/p/Df7cq6LOcEq/',
  ),
  CulturalEvent(
    id: 'taller-lettering-2026',
    title: 'Taller de Lettering con Nicoll Ortiz',
    category: 'Arte',
    venue: 'Museo Santiago Uceda Castillo · Huacas de Moche',
    organizer: 'Huacas de Moche · Tiempo de Huacas',
    description:
        'Taller de lettering con Nicoll Ortiz para participantes de 13 a 17 años. Cupos limitados; inscripciones en el enlace de la biografía del organizador. Ingreso libre informado por el usuario.',
    start: DateTime(2026, 12, 5, 15),
    latitude: -8.141562,
    longitude: -78.99215,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/lettering-cover.webp',
    source:
        'Flyer de Taller de Lettering; ingreso libre informado por el usuario',
    sourceUrl: 'https://www.instagram.com/p/DgMFpcFM-Sn/',
  ),
  CulturalEvent(
    id: 'tiempo-vinilos-2026',
    title: 'Tiempo de Vinilos con DJ Cactus',
    category: 'Música',
    venue: 'Museo Santiago Uceda Castillo · Huacas de Moche',
    organizer: 'Huacas de Moche · Tiempo de Huacas',
    description:
        'Sesión de vinilos con DJ Cactus en el Museo Santiago Uceda Castillo, de 3:00 p. m. a 8:00 p. m. Ingreso libre informado por el usuario; el flyer no indica requisitos de ingreso.',
    start: DateTime(2026, 12, 5, 15),
    endsAt: DateTime(2026, 12, 5, 20),
    latitude: -8.141562,
    longitude: -78.99215,
    price: 0,
    priceKnown: true,
    approximateLocation: false,
    imageAsset: 'assets/images/events/vinilos-cover.webp',
    source:
        'Flyer de Tiempo de Vinilos; ingreso libre informado por el usuario',
    sourceUrl: 'https://www.instagram.com/p/DgYyFviInJG/',
  ),
  CulturalEvent(
    id: 'feria-vinilo-viernes-2026',
    title: 'XIX Feria del Disco de Vinilo · viernes',
    category: 'Música',
    venue: 'Alianza Francesa de Trujillo · Jr. San Martín 858',
    organizer: 'Feria del Disco de Vinilo Trujillo',
    description:
        'Feria del Disco de Vinilo Trujillo 2026. Viernes 11 de diciembre, de 10:00 a. m. a 8:00 p. m. Entrada libre.',
    start: DateTime(2026, 12, 11, 10),
    endsAt: DateTime(2026, 12, 11, 20),
    latitude: -8.106319,
    longitude: -79.02605,
    price: 0,
    approximateLocation: false,
    imageAsset: 'assets/images/events/feria-vinilo-cover.webp',
    source:
        'Flyer de la XIX Feria del Disco de Vinilo proporcionado por el usuario',
  ),
  CulturalEvent(
    id: 'feria-vinilo-sabado-2026',
    title: 'XIX Feria del Disco de Vinilo · sábado',
    category: 'Música',
    venue: 'Alianza Francesa de Trujillo · Jr. San Martín 858',
    organizer: 'Feria del Disco de Vinilo Trujillo',
    description:
        'Feria del Disco de Vinilo Trujillo 2026. Sábado 12 de diciembre, de 10:00 a. m. a 8:00 p. m. Entrada libre.',
    start: DateTime(2026, 12, 12, 10),
    endsAt: DateTime(2026, 12, 12, 20),
    latitude: -8.106319,
    longitude: -79.02605,
    price: 0,
    approximateLocation: false,
    imageAsset: 'assets/images/events/feria-vinilo-cover.webp',
    source:
        'Flyer de la XIX Feria del Disco de Vinilo proporcionado por el usuario',
  ),
];

List<CulturalEvent> catalogWithPublishedEvents(
  List<CulturalEvent> bundled,
  List<CulturalEvent> published, {
  bool includeBundled = true,
}) {
  final base = !includeBundled
      ? const <CulturalEvent>[]
      : published.isEmpty
      ? bundled
      : bundled.where((event) => !event.illustrative);
  return <String, CulturalEvent>{
    for (final event in base) event.id: event,
    for (final event in published) event.id: event,
  }.values.toList();
}

List<CulturalEvent> filterEvents(
  List<CulturalEvent> events, {
  String query = '',
  String? category,
  bool freeOnly = false,
  double? maxPrice,
  String? area,
  DateTime? day,
  Set<String> interests = const {},
  Set<String> liked = const {},
  double? lat,
  double? lng,
  double? radius,
  bool upcomingOnly = false,
  bool discoveryOrder = false,
  DateTime? now,
}) {
  final currentTime = now ?? DateTime.now();
  int dateGroup(CulturalEvent e) => sameDay(e.start, currentTime)
      ? 0
      : e.hasFinishedAt(currentTime)
      ? 2
      : 1;
  String normalize(String s) {
    var out = s.toLowerCase();
    for (final pair in [
      ['á', 'a'],
      ['é', 'e'],
      ['í', 'i'],
      ['ó', 'o'],
      ['ú', 'u'],
      ['ñ', 'n'],
    ]) {
      out = out.replaceAll(pair[0], pair[1]);
    }
    return out;
  }

  final likedCategories = events
      .where((e) => liked.contains(e.id))
      .map((e) => e.category)
      .toSet();
  final result = events
      .where(
        (e) =>
            (!upcomingOnly || !e.hasFinishedAt(currentTime)) &&
            (category == null || e.category == category) &&
            (!freeOnly || (e.priceKnown && e.price == 0)) &&
            (maxPrice == null || (e.priceKnown && e.price <= maxPrice)) &&
            (area == null || normalize(e.venue).contains(normalize(area))) &&
            (day == null || sameDay(e.start, day)) &&
            normalize(
              '${e.title} ${e.venue} ${e.category}',
            ).contains(normalize(query.trim())) &&
            (radius == null ||
                lat == null ||
                lng == null ||
                e.distanceFrom(lat, lng) <= radius),
      )
      .toList();
  int score(CulturalEvent e) =>
      (interests.contains(e.category) ? 2 : 0) +
      (likedCategories.contains(e.category) ? 1 : 0);
  result.sort((a, b) {
    if (discoveryOrder) {
      final group = dateGroup(a).compareTo(dateGroup(b));
      if (group != 0) return group;
      if (dateGroup(a) == 2) return b.start.compareTo(a.start);
    }
    if (a.illustrative != b.illustrative) {
      return a.illustrative ? 1 : -1;
    }
    final rank = score(b).compareTo(score(a));
    return rank != 0 ? rank : a.start.compareTo(b.start);
  });
  return result;
}
