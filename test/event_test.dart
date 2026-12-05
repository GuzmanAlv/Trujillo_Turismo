import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:trujillo_cultura/src/event.dart';
import 'package:trujillo_cultura/src/services.dart';
import 'package:trujillo_cultura/src/state.dart';

import 'memory_store.dart';

void main() {
  test(
    'Discovery keeps all 11 flyers and puts the four December 5 events first',
    () {
      final events = filterEvents(
        flyerEvents(),
        discoveryOrder: true,
        now: DateTime(2026, 12, 5, 12),
        interests: {'Danza'},
      );
      expect(events, hasLength(11));
      expect(events.take(4).map((e) => e.id).toSet(), {
        'clausura-lectura-2026',
        'festival-karate-2026',
        'taller-lettering-2026',
        'tiempo-vinilos-2026',
      });
      expect(events.last.start.isBefore(DateTime(2026, 12, 5)), isTrue);
      final today = filterEvents(flyerEvents(), day: DateTime(2026, 12, 5));
      expect(today, hasLength(4));
    },
  );
  test('Upcoming filter includes ongoing events until their end', () {
    final noon = filterEvents(
      flyerEvents(),
      upcomingOnly: true,
      now: DateTime(2026, 12, 5, 12),
    );
    expect(noon, hasLength(9));
    expect(noon.any((e) => e.id == 'festival-karate-2026'), isTrue);
    final afternoon = filterEvents(
      flyerEvents(),
      upcomingOnly: true,
      now: DateTime(2026, 12, 5, 14),
    );
    expect(afternoon.any((e) => e.id == 'festival-karate-2026'), isFalse);
    expect(afternoon.any((e) => e.id == 'tiempo-vinilos-2026'), isTrue);
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  final events = demoEvents(DateTime(2026, 10, 19));
  test(
    'Firebase simulation includes flyers only when requested, without duplicates',
    () {
      final flyers = flyerEvents();
      expect(
        catalogWithPublishedEvents(flyers, [], includeBundled: false),
        isEmpty,
      );
      expect(
        catalogWithPublishedEvents(flyers, [], includeBundled: true),
        hasLength(flyers.length),
      );
      final source = flyers.first;
      final published = CulturalEvent(
        id: source.id,
        title: 'Datos actualizados por el administrador',
        category: source.category,
        venue: source.venue,
        organizer: source.organizer,
        description: source.description,
        start: source.start,
        latitude: source.latitude,
        longitude: source.longitude,
        price: source.price,
      );
      final combined = catalogWithPublishedEvents(flyers, [
        published,
      ], includeBundled: true);
      expect(combined, hasLength(flyers.length));
      expect(
        combined.where((event) => event.id == source.id).single,
        same(published),
      );
      expect(combined.every((event) => !event.illustrative), isTrue);
      expect(
        catalogWithPublishedEvents(flyers, [published], includeBundled: false),
        [published],
      );
    },
  );
  test('Firebase catalog keeps flyers and falls back to bundled demo', () {
    final bundled = [...events, ...flyerEvents()];
    expect(catalogWithPublishedEvents(bundled, []), hasLength(29));
    final remote = CulturalEvent(
      id: 'clausura-lectura-2026',
      title: 'Lectura actualizada',
      category: 'Educación',
      venue: 'Trujillo',
      organizer: 'Organizador',
      description: 'Publicación actualizada',
      start: DateTime(2026, 12, 5, 9),
      latitude: -8.11,
      longitude: -79.03,
      price: 0,
    );
    final combined = catalogWithPublishedEvents(bundled, [remote]);
    expect(combined, hasLength(11));
    expect(combined.any((e) => e.illustrative), isFalse);
    expect(
      combined.firstWhere((e) => e.id == remote.id).title,
      'Lectura actualizada',
    );
  });
  test('Municipal flyers use free admission confirmed by the user', () async {
    final flyers = flyerEvents();
    expect(flyers, hasLength(11));
    expect(flyers.map((e) => e.id).toSet(), hasLength(11));
    final municipal = flyers.take(5).toList();
    expect(
      municipal.every(
        (e) =>
            !e.illustrative &&
            e.priceKnown &&
            e.price == 0 &&
            !e.approximateLocation,
      ),
      isTrue,
    );
    expect(municipal.every((e) => e.priceLabel == 'Ingreso libre'), isTrue);
    expect(municipal.first.start, DateTime(2026, 12, 5, 9));
    expect(municipal.last.start, DateTime(2026, 12, 5, 8));
    expect(filterEvents(flyers, freeOnly: true), hasLength(9));
    expect(flyers[5].start, DateTime(2026, 12, 19, 19));
    expect(flyers[6].start, DateTime(2026, 12, 20, 18));
    expect(flyers[5].priceLabel, 'Desde S/ 45');
    expect(flyers[6].priceLabel, 'Desde S/ 45');
    expect(flyers[7].start, DateTime(2026, 12, 5, 15));
    expect(flyers[8].start, DateTime(2026, 12, 5, 15));
    expect(
      flyers.skip(7).take(2).every((e) => e.priceLabel == 'Ingreso libre'),
      isTrue,
    );
    expect(flyers[9].start, DateTime(2026, 12, 11, 10));
    expect(flyers[10].start, DateTime(2026, 12, 12, 10));
    expect(
      flyers.skip(9).every((e) => e.priceLabel == 'Ingreso libre'),
      isTrue,
    );
    expect(
      filterEvents([
        ...events,
        ...flyers,
      ]).take(5).every((e) => !e.illustrative),
      isTrue,
    );
    for (final event in flyers) {
      final bytes = await rootBundle.load(event.imageAsset!);
      expect(bytes.lengthInBytes, greaterThan(0));
    }
  });
  test('An event finishes at its known end or at the end of its day', () {
    final withEnd = flyerEvents().firstWhere(
      (e) => e.id == 'feria-vinilo-viernes-2026',
    );
    expect(withEnd.hasFinishedAt(DateTime(2026, 12, 11, 19, 59)), isFalse);
    expect(withEnd.hasFinishedAt(DateTime(2026, 12, 11, 20)), isTrue);
    final withoutEnd = flyerEvents().firstWhere(
      (e) => e.id == 'clausura-lectura-2026',
    );
    expect(withoutEnd.hasFinishedAt(DateTime(2026, 12, 5, 23, 59)), isFalse);
    expect(withoutEnd.hasFinishedAt(DateTime(2026, 12, 6)), isTrue);
  });
  test(
    'Finished events cannot be newly saved, but old saves can be removed',
    () async {
      final state = AppState(store: MemoryStore());
      await state.initialize();
      await state.demoLogin('Ana');
      final past = CulturalEvent(
        id: 'past-event',
        title: 'Evento pasado',
        category: 'Arte',
        venue: 'Trujillo',
        organizer: 'Organizador',
        description: 'Actividad finalizada',
        start: DateTime.now().subtract(const Duration(days: 3)),
        latitude: -8.11,
        longitude: -79.03,
        price: 0,
      );
      state.events.add(past);
      await state.toggleSaved(past.id);
      expect(state.saved, isEmpty);
      state.saved.add(past.id);
      await state.toggleSaved(past.id);
      expect(state.saved, isEmpty);
    },
  );
  test(
    'Demo catalog has varied categories and unique bundled covers',
    () async {
      expect(events, hasLength(18));
      expect(events.map((e) => e.id).toSet(), hasLength(events.length));
      expect(events.map((e) => e.imageAsset).toSet(), hasLength(events.length));
      for (final category in categories.take(6)) {
        expect(events.where((e) => e.category == category), hasLength(3));
      }
      for (final event in events) {
        expect(event.description, contains('Evento ficticio'));
        final bytes = await rootBundle.load(event.imageAsset!);
        expect(bytes.lengthInBytes, greaterThan(0));
      }
    },
  );
  test(
    'Accent insensitive search composes with category, date and free filters',
    () {
      final result = filterEvents(
        events,
        query: 'musica',
        category: 'Música',
        freeOnly: true,
        day: DateTime(2026, 10, 27),
      );
      expect(result.map((e) => e.id), ['musica']);
      expect(filterEvents(events, query: 'no such event'), isEmpty);
    },
  );
  test('Recommendations rank interests and likes, with chronological ties', () {
    expect(
      filterEvents(events, interests: {'Teatro'}).first.category,
      'Teatro',
    );
    expect(
      filterEvents(
        events,
        liked: {'jazz'},
      ).take(2).every((e) => e.category == 'Música'),
      isTrue,
    );
  });
  test('Guests cannot change personal data', () async {
    final state = AppState(store: MemoryStore());
    await state.initialize();
    final interests = Set<String>.of(state.interests);
    await state.toggleSaved('marinera');
    await state.toggleLiked('jazz');
    await state.toggleInterest('Teatro');
    await state.saveDraft({'title': 'Blocked'});
    expect(
      await state.setReminderPreference(dayBefore: true, enabled: true),
      isFalse,
    );
    expect(state.saved, isEmpty);
    expect(state.liked, isEmpty);
    expect(state.interests, interests);
    expect(state.dayRemindersEnabled, isFalse);
    expect(state.drafts, isEmpty);
  });
  test('Removing a saved event clears both reminder choices', () async {
    final store = MemoryStore();
    final state = AppState(store: store);
    await state.initialize();
    await state.demoLogin('Ana');
    state.saved.add('marinera');
    state.reminderIds.add('marinera');
    state.dayBeforeReminderIds.add('marinera');
    await state.toggleSaved('marinera');
    expect(state.saved, isEmpty);
    expect(state.reminderIds, isEmpty);
    expect(state.dayBeforeReminderIds, isEmpty);
    expect(await store.getStringList('dayBeforeReminders'), isEmpty);
  });
  test(
    'Demo registration persists, validates credentials and isolates accounts',
    () async {
      final store = MemoryStore();
      final state = AppState(store: store);
      await state.initialize();
      await state.authenticate(
        ' ANA@example.test ',
        'clave-demo',
        register: true,
        displayName: 'Ana',
      );
      await state.toggleSaved('marinera');
      await state.finishInterests();
      await state.signOut();
      await expectLater(
        state.authenticate(
          'ana@example.test',
          'incorrecta',
          register: false,
          displayName: '',
        ),
        throwsStateError,
      );
      expect(state.loggedIn, isFalse);
      await expectLater(
        state.authenticate(
          'ana@example.test',
          'clave-demo',
          register: true,
          displayName: 'Otra',
        ),
        throwsStateError,
      );
      await state.authenticate(
        'bea@example.test',
        'otra-clave',
        register: true,
        displayName: 'Bea',
      );
      expect(state.saved, isEmpty);
      await state.signOut();
      final restored = AppState(store: store);
      await restored.initialize();
      await restored.authenticate(
        'ana@example.test',
        'clave-demo',
        register: false,
        displayName: '',
      );
      expect(restored.name, 'Ana');
      expect(restored.saved, contains('marinera'));
      expect(restored.interestsChosen, isTrue);
      final session = AppState(store: store);
      await session.initialize();
      expect(session.loggedIn, isTrue);
      expect(session.email, 'ana@example.test');
      expect(session.saved, contains('marinera'));
      expect(
        store.values['demoAccounts'].toString(),
        isNot(contains('clave-demo')),
      );
    },
  );
  test('Distance filter excludes Huanchaco from downtown 5 km radius', () {
    final result = filterEvents(events, lat: -8.1116, lng: -79.0287, radius: 5);
    expect(result.any((e) => e.id == 'marinera'), isTrue);
    expect(result.any((e) => e.id == 'sabores'), isFalse);
    expect(events.first.distanceFrom(-8.1116, -79.0287), closeTo(0, .001));
  });
  test('Budget and zone filters combine for survey priorities', () {
    final result = filterEvents(events, maxPrice: 30, area: 'Huanchaco');
    expect(result, isNotEmpty);
    expect(
      result.every((e) => e.price <= 30 && e.venue.contains('Huanchaco')),
      isTrue,
    );
  });
  test(
    'Installed demo moves old event dates to November 27 or later',
    () async {
      final state = AppState(store: MemoryStore());
      await state.prefs.setString(
        'demoAnchor',
        DateTime(2026, 11, 20).toIso8601String(),
      );
      await state.initialize();
      expect(state.events.first.start, DateTime(2026, 11, 27, 18));
      expect(
        state.events.every((e) => !e.start.isBefore(DateTime(2026, 11, 27))),
        isTrue,
      );
    },
  );
  test('Organizer request stays with its local demo account', () async {
    final store = MemoryStore();
    final state = AppState(store: store);
    await state.initialize();
    await state.authenticate(
      'ana@example.test',
      'clave-demo',
      register: true,
      displayName: 'Ana',
    );
    await state.applyAsOrganizer({
      'organization': 'Cultura Norte',
      'contact': 'ana@example.test',
      'activity': 'Ferias',
    });
    expect(state.organizerApplication?['status'], 'pending');
    await state.signOut();
    await state.authenticate(
      'bea@example.test',
      'otra-clave',
      register: true,
      displayName: 'Bea',
    );
    expect(state.organizerApplication, isNull);
    await state.signOut();
    await state.authenticate(
      'ana@example.test',
      'clave-demo',
      register: false,
      displayName: '',
    );
    expect(state.organizerApplication?['organization'], 'Cultura Norte');
  });
  test(
    'Agenda, interests, likes, profile and drafts survive state recreation',
    () async {
      final store = MemoryStore();
      final a = AppState(store: store);
      await a.initialize();
      await a.demoLogin('Ana');
      await a.toggleSaved('marinera');
      await a.toggleLiked('jazz');
      await a.toggleInterest('Teatro');
      await a.applyAsOrganizer({'organization': 'Cultura Norte'});
      final reviewer = AppState(store: store);
      await reviewer.initialize();
      await reviewer.editorial.refresh('admin', isAdmin: true);
      await reviewer.editorial.review('Ana', application: true, approve: true);
      await a.refreshEditorial();
      await a.saveDraft({'title': 'Mi evento'});
      reviewer.dispose();
      final b = AppState(store: store);
      await b.initialize();
      expect(b.saved, contains('marinera'));
      expect(b.liked, contains('jazz'));
      expect(b.interests, contains('Teatro'));
      expect(b.name, 'Ana');
      expect(b.drafts.single['title'], 'Mi evento');
      expect(b.events.first.start, a.events.first.start);
      await b.toggleSaved('marinera');
      final c = AppState(store: store);
      await c.initialize();
      expect(c.saved, isEmpty);
    },
  );

  test('Profile image choice persists and stays with its account', () async {
    final store = MemoryStore();
    final state = AppState(store: store);
    await state.initialize();
    await state.authenticate(
      'ana@example.test',
      'clave-ana',
      register: true,
      displayName: 'Ana',
    );
    await state.setProfileAvatar('chica-rizos');
    expect(state.profileAvatarId, 'chica-rizos');
    await state.signOut();
    await state.authenticate(
      'bea@example.test',
      'clave-bea',
      register: true,
      displayName: 'Bea',
    );
    expect(state.profileAvatarId, isNull);
    await state.setProfilePhoto('/local/bea.jpg');
    await state.signOut();
    await state.authenticate(
      'ana@example.test',
      'clave-ana',
      register: false,
      displayName: '',
    );
    expect(state.profileAvatarId, 'chica-rizos');
    expect(state.profilePhotoPath, isNull);
    final restored = AppState(store: store);
    await restored.initialize();
    expect(restored.profileAvatarId, 'chica-rizos');
  });

  test(
    'Profile reminder choices apply to saved events and stay per account',
    () async {
      final reminders = _TestReminderService();
      final state = AppState(store: MemoryStore(), reminderService: reminders);
      await state.initialize();
      final event = CulturalEvent(
        id: 'proximo',
        title: 'Evento próximo',
        category: 'Arte',
        venue: 'Trujillo',
        organizer: 'Organizador',
        description: 'Actividad',
        start: DateTime.now().add(const Duration(days: 3)),
        latitude: -8.1,
        longitude: -79.0,
        price: 0,
      );
      state.events = [event];
      await state.authenticate(
        'ana@example.test',
        'clave-ana',
        register: true,
        displayName: 'Ana',
      );
      reminders.permissionGranted = false;
      expect(
        await state.setReminderPreference(dayBefore: true, enabled: true),
        isFalse,
      );
      expect(state.dayRemindersEnabled, isFalse);
      reminders.permissionGranted = true;
      await state.setReminderPreference(dayBefore: true, enabled: true);
      await state.setReminderPreference(dayBefore: false, enabled: true);
      expect(reminders.scheduled, isEmpty);
      await state.toggleSaved(event.id);
      expect(reminders.scheduled, {'proximo:day', 'proximo:hour'});
      await state.setReminderPreference(dayBefore: false, enabled: false);
      expect(reminders.scheduled, {'proximo:day'});
      await state.setReminderPreference(dayBefore: false, enabled: true);
      expect(reminders.scheduled, {'proximo:day', 'proximo:hour'});
      await state.setReminderPreference(dayBefore: false, enabled: false);
      await state.signOut();
      expect(reminders.scheduled, isEmpty);
      await state.authenticate(
        'ana@example.test',
        'clave-ana',
        register: false,
        displayName: '',
      );
      expect(state.dayRemindersEnabled, isTrue);
      expect(state.hourRemindersEnabled, isFalse);
      expect(reminders.scheduled, {'proximo:day'});
      await state.toggleSaved(event.id);
      expect(reminders.scheduled, isEmpty);
      await state.signOut();
      await state.authenticate(
        'bea@example.test',
        'clave-bea',
        register: true,
        displayName: 'Bea',
      );
      expect(state.dayRemindersEnabled, isFalse);
      expect(state.hourRemindersEnabled, isFalse);
    },
  );
}

class _TestReminderService extends ReminderService {
  bool permissionGranted = true;
  final scheduled = <String>{};

  @override
  Future<void> initialize() async {
    ready = true;
  }

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<bool> schedule(CulturalEvent event, {bool dayBefore = false}) async {
    if (!permissionGranted) return false;
    scheduled.add('${event.id}:${dayBefore ? 'day' : 'hour'}');
    return true;
  }

  @override
  Future<void> cancel(String id, {bool dayBefore = false}) async {
    scheduled.remove('$id:${dayBefore ? 'day' : 'hour'}');
  }
}
