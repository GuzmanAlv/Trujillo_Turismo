import 'package:geocoding/geocoding.dart';

const trujilloDistricts = <String>[
  'Trujillo',
  'Alto Trujillo',
  'El Porvenir',
  'Florencia de Mora',
  'Huanchaco',
  'La Esperanza',
  'Laredo',
  'Moche',
  'Poroto',
  'Salaverry',
  'Simbal',
  'Víctor Larco Herrera',
];

String _normalizedDistrict(String value) => value
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceFirst(RegExp(r'^distrito (de |del )?'), '')
    .trim();

String? districtFromPlacemarks(Iterable<Placemark> placemarks) {
  final names = placemarks
      .expand(
        (place) => [
          place.locality,
          place.subLocality,
          place.subAdministrativeArea,
          place.name,
        ],
      )
      .whereType<String>()
      .map(_normalizedDistrict)
      .toSet();

  for (final district in trujilloDistricts.skip(1)) {
    final normalized = _normalizedDistrict(district);
    if (names.contains(normalized) ||
        (district == 'Víctor Larco Herrera' &&
            names.contains('victor larco'))) {
      return district;
    }
  }
  return names.contains('trujillo') ? 'Trujillo' : null;
}
