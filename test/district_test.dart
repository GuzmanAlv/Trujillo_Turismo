import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:trujillo_cultura/src/district.dart';
import 'package:trujillo_cultura/src/state.dart';

import 'memory_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'District lookup prefers a specific district over Trujillo province',
    () {
      expect(
        districtFromPlacemarks([
          const Placemark(locality: 'Trujillo', subLocality: 'Huanchaco'),
        ]),
        'Huanchaco',
      );
      expect(
        districtFromPlacemarks([
          const Placemark(
            locality: 'Distrito de Victor Larco',
            subAdministrativeArea: 'Trujillo',
          ),
        ]),
        'Víctor Larco Herrera',
      );
      expect(
        districtFromPlacemarks([const Placemark(locality: 'La Noria')]),
        isNull,
      );
      expect(
        districtFromPlacemarks([
          const Placemark(
            locality: 'Alto Trujillo',
            subAdministrativeArea: 'Trujillo',
          ),
        ]),
        'Alto Trujillo',
      );
    },
  );

  test('Manually chosen district survives state recreation', () async {
    final store = MemoryStore();
    final first = AppState(store: store);
    await first.initialize();
    await first.setDistrict('  Moche  ');
    expect(first.district, 'Moche');
    first.dispose();

    final second = AppState(store: store);
    await second.initialize();
    expect(second.district, 'Moche');
    second.dispose();
  });
}
