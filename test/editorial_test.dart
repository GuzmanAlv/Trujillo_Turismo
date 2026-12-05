import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/editorial.dart';
import 'package:trujillo_cultura/src/routes.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Demo administrator role follows the configured email', () async {
    const configuredEmail = String.fromEnvironment('DEMO_ADMIN_EMAIL');
    final state = AppState(store: MemoryStore());
    await state.initialize();
    await state.authenticateDemo(
      'admin@example.test',
      'clave-demo',
      register: true,
      displayName: 'Admin',
    );
    expect(state.isAdministrator, configuredEmail == 'admin@example.test');
    state.dispose();
  });

  Map<String, dynamic> event() => {
    'title': 'Festival',
    'organizer': 'Cultura Norte',
    'venue': 'Plaza',
    'description': 'Programa cultural',
    'category': 'Arte',
    'start': DateTime.now().add(const Duration(days: 3)).toIso8601String(),
    'latitude': -8.11,
    'longitude': -79.02,
    'price': 0,
    'imageBase64': 'aW1hZ2U=',
  };
  test(
    'Application, approval, review and publication across accounts',
    () async {
      final store = MemoryStore();
      final organizer = EditorialRepository(store),
          admin = EditorialRepository(store);
      await organizer.refresh('ana', isAdmin: false);
      await organizer.apply({'organization': 'Cultura Norte'});
      await expectLater(organizer.save(event()), throwsStateError);
      expect(organizer.submissions, isEmpty);
      await expectLater(
        organizer.review('ana', application: true, approve: true),
        throwsStateError,
      );
      await admin.refresh('admin', isAdmin: true);
      await admin.review('ana', application: true, approve: true);
      await organizer.refresh('ana', isAdmin: false);
      expect(organizer.organizer, isTrue);
      await organizer.save(event());
      final id = organizer.submissions.single['id'] as String;
      await organizer.save({...event(), 'id': id, 'imageBase64': ''});
      await expectLater(organizer.submit(id), throwsStateError);
      await organizer.save({...event(), 'id': id});
      await organizer.submit(id);
      expect(await organizer.publishedLocal(), isEmpty);
      await admin.refresh('admin', isAdmin: true);
      await admin.review(id, application: false, approve: true);
      expect((await organizer.publishedLocal()).single.title, 'Festival');
      expect((await organizer.publishedLocal()).single.imageBase64, 'aW1hZ2U=');
      await expectLater(
        admin.review(id, application: false, approve: true),
        throwsStateError,
      );
      await organizer.refresh('bea', isAdmin: false);
      expect(organizer.submissions, isEmpty);
      expect(organizer.applications, isEmpty);
      expect(organizer.organizer, isFalse);
      await organizer.refresh(null, isAdmin: true);
      expect(organizer.admin, isFalse);
    },
  );
  test(
    'Rejected event can be corrected and sent again, invalid coordinates blocked',
    () async {
      final store = MemoryStore();
      final r = EditorialRepository(store);
      await r.refresh('ana', isAdmin: true);
      await r.save(event());
      final id = r.submissions.single['id'] as String;
      await r.submit(id);
      await r.review(
        id,
        application: false,
        approve: false,
        note: 'Corregir lugar',
      );
      await r.save({...event(), 'id': id, 'latitude': 100});
      await expectLater(r.submit(id), throwsStateError);
      await r.save({...event(), 'id': id, 'venue': 'Teatro'});
      await r.submit(id);
      expect(r.submissions.single['status'], 'pending');
    },
  );
  test('Polyline and route parsing match Google encoded format', () {
    final points = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(points.length, 3);
    expect(points.first.latitude, 38.5);
    expect(points.last.longitude, -126.453);
    expect(() => decodePolyline('_'), throwsFormatException);
    expect(() => RouteResult.fromJson({'routes': []}), throwsStateError);
    final r = RouteResult.fromJson({
      'routes': [
        {
          'distanceMeters': 1500,
          'duration': '91.2s',
          'polyline': {'encodedPolyline': '_p~iF~ps|U'},
        },
      ],
    });
    expect(r.seconds, 92);
    expect(r.meters, 1500);
  });
}
