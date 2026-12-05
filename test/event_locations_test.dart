import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/event.dart';
import 'package:trujillo_cultura/src/event_marker_groups.dart';

void main() {
  test(
    'Bundled venue points match the verified Firestore correction manifest',
    () {
      final venues =
          jsonDecode(
                File('tool/verified_event_locations.json').readAsStringSync(),
              )
              as List;
      final events = {for (final event in flyerEvents()) event.id: event};
      final ids = <String>{};
      for (final venue in venues) {
        for (final id in venue['ids'] as List) {
          expect(ids.add(id as String), isTrue);
          final event = events[id]!;
          expect(event.latitude, venue['latitude']);
          expect(event.longitude, venue['longitude']);
          expect(event.approximateLocation, isFalse);
          if (venue['venue'] != null) expect(event.venue, venue['venue']);
        }
      }
      expect(ids, events.keys.toSet());
    },
  );
  test(
    'Karate and library share Gildemeister, other venues keep their own points',
    () {
      final groups = groupEventsByLocation(flyerEvents());
      final pool = groups.singleWhere(
        (group) => group.any((e) => e.id == 'festival-karate-2026'),
      );
      expect(pool.map((e) => e.id).toSet(), {
        'festival-karate-2026',
        'clausura-musica-2026',
        'clausura-lectura-2026',
      });
      expect(pool.first.latitude, closeTo(-8.11698, .00001));
      expect(pool.first.longitude, closeTo(-79.02419, .00001));
      expect(groups.length, 6);
      expect(groups.expand((group) => group).length, 11);
    },
  );
}
