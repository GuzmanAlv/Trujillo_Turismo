import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/app.dart';
import 'package:trujillo_cultura/src/event.dart';
import 'package:trujillo_cultura/src/profile.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

void main() {
  testWidgets(
    'Finished event is labeled and cannot be saved from either view',
    (tester) async {
      final state = AppState(store: MemoryStore());
      await state.initialize();
      await state.demoLogin('Ana');
      final past = CulturalEvent(
        id: 'finished-widget',
        title: 'Taller finalizado',
        category: 'Arte',
        venue: 'Trujillo',
        organizer: 'Organizador',
        description: 'Actividad terminada',
        start: DateTime.now().subtract(const Duration(days: 3)),
        latitude: -8.11,
        longitude: -79.03,
        price: 0,
      );
      state.events = [past];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EventCard(event: past, state: state),
          ),
        ),
      );
      expect(find.text('EVENTO FINALIZADO'), findsOneWidget);
      expect(find.text('Finalizado'), findsOneWidget);
      expect(
        tester.widget<TextButton>(find.byType(TextButton)).onPressed,
        isNull,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: EventDetail(event: past, state: state),
        ),
      );
      expect(find.text('Evento finalizado'), findsWidgets);
      expect(find.textContaining('Esta actividad ya terminó'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(find.text('Ruta a pie en Google Maps'), findsNothing);
    },
  );

  Future<void> registerDemo(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Regístrate aquí'));
    await tester.tap(find.text('Regístrate aquí'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('auth-name')), 'Ana');
    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'clave-demo',
    );
    await tester.enterText(
      find.byKey(const Key('auth-confirmation')),
      'clave-demo',
    );
    await tester.ensureVisible(find.text('Registrarme'));
    await tester.tap(find.text('Registrarme'));
    await tester.pumpAndSettle();
  }

  Future<AppState> launch(WidgetTester tester, {bool signedIn = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState(store: MemoryStore());
    await state.initialize();
    if (signedIn) await state.demoLogin('Ana');
    await tester.pumpWidget(TramaApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('Guest save requires access and resumes after login', (
    tester,
  ) async {
    final state = await launch(tester);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);
    expect(find.textContaining('Olvidaste'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Explorar como invitado →'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Explorar como invitado →'), findsOneWidget);
    await tester.tap(find.text('Explorar como invitado →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mi agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Tus planes, en tu espacio'), findsOneWidget);
    expect(find.text('Tu agenda cultural'), findsNothing);
    await tester.tap(find.text('Descubrir'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Guardar').hitTestable(),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Guardar').hitTestable().first);
    await tester.pumpAndSettle();
    expect(state.saved, isEmpty);
    await tester.tap(find.text('Seguir explorando'));
    await tester.pumpAndSettle();
    expect(state.saved, isEmpty);
    await tester.tap(find.text('Guardar').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar a mi espacio').hitTestable().first);
    await tester.pumpAndSettle();
    await registerDemo(tester);
    await tester.pumpAndSettle();
    expect(find.text('¿Qué te gustaría descubrir?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Empezar a descubrir'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Empezar a descubrir'));
    await tester.pumpAndSettle();
    expect(state.saved, hasLength(1));
    await tester.tap(find.text('Mi agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Tu agenda cultural'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Welcome login offers interests and sign out restores welcome', (
    tester,
  ) async {
    await launch(tester);

    await registerDemo(tester);
    await tester.pumpAndSettle();
    expect(find.text('¿Qué te gustaría descubrir?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Empezar a descubrir'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Empezar a descubrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mi perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Ana'), findsOneWidget);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Explorar como invitado →'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Explorar como invitado →'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'incorrecta',
    );
    await tester.ensureVisible(find.text('Ingresar'));
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Correo o contraseña incorrectos'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'clave-demo',
    );
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué hacemos\nhoy?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Returning user skips welcome and map works', (tester) async {
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'isLocationServiceEnabled' ? false : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await launch(tester, signedIn: true);
    expect(find.text('¿Qué hacemos\nhoy?'), findsOneWidget);
    expect(find.text('Explorar como invitado →'), findsNothing);
    await tester.tap(find.text('Cerca de mí'));
    await tester.pumpAndSettle();
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Location and profile sit at the right edge of the header', (
    tester,
  ) async {
    await launch(tester, signedIn: true);
    final profile = find.byTooltip('Tu perfil e intereses');
    final location = find.text('Trujillo');
    expect(find.bySemanticsLabel('TrujilloFest'), findsOneWidget);
    expect(tester.getTopRight(profile).dx, greaterThan(375));
    expect(tester.getTopLeft(location).dx, greaterThan(220));
    expect(
      tester.getTopRight(location).dx,
      lessThan(tester.getTopLeft(profile).dx),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('Header district can be changed without location permission', (
    tester,
  ) async {
    final state = await launch(tester, signedIn: true);
    await tester.tap(find.text('Trujillo').first);
    await tester.pumpAndSettle();
    expect(find.text('Tu distrito'), findsOneWidget);
    expect(find.text('Usar mi ubicación'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Huanchaco');
    await tester.tap(find.text('Guardar distrito'));
    await tester.pumpAndSettle();
    expect(state.district, 'Huanchaco');
    expect(find.text('Huanchaco'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Discover has no quick filters; free entry remains in filter sheet',
    (tester) async {
      await launch(tester, signedIn: true);
      expect(find.widgetWithText(FilterChip, 'Gratis'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Danza'), findsNothing);
      await tester.tap(find.byTooltip('Filtros'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solo ingreso libre'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ver eventos'));
      await tester.tap(find.text('Ver eventos'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Ingreso libre'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Filter sheet uses event categories instead of zones', (
    tester,
  ) async {
    await launch(tester, signedIn: true);
    await tester.tap(find.byTooltip('Filtros'));
    await tester.pumpAndSettle();
    expect(find.text('Categoría'), findsOneWidget);
    expect(find.text('Zona'), findsNothing);
    final danzaOption = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(ChoiceChip, 'Danza'),
    );
    await tester.ensureVisible(danzaOption);
    await tester.tap(danzaOption);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(danzaOption).selected, isTrue);
    await tester.ensureVisible(find.text('Ver eventos'));
    await tester.tap(find.text('Ver eventos'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Danza'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile icon opens cartoon avatars and saves selection', (
    tester,
  ) async {
    final state = await launch(tester, signedIn: true);
    await tester.tap(find.text('Mi perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-avatar-button')));
    await tester.pumpAndSettle();
    expect(find.text('Tu imagen de perfil'), findsOneWidget);
    expect(find.text('Rizos'), findsOneWidget);
    expect(find.text('Ondas'), findsOneWidget);
    await tester.tap(find.text('Rizos'));
    await tester.pumpAndSettle();
    expect(state.profileAvatarId, 'chica-rizos');
    await tester.tap(find.byKey(const Key('profile-avatar-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ondas'));
    await tester.pumpAndSettle();
    expect(state.profileAvatarId, 'chico-ondas');
    await tester.tap(find.text('Descubrir'));
    await tester.pumpAndSettle();
    final discoverAvatar = find.descendant(
      of: find.byKey(const Key('discover-profile-button')),
      matching: find.byType(CircleAvatar),
    );
    expect(
      tester.widget<CircleAvatar>(discoverAvatar).backgroundImage,
      const AssetImage('assets/images/avatars/chico-ondas.webp'),
    );
    await tester.tap(find.byKey(const Key('discover-profile-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-avatar-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile shows two reminder choices instead of nearby alerts', (
    tester,
  ) async {
    await launch(tester, signedIn: true);
    await tester.tap(find.text('Mi perfil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Un día antes'),
      180,
      scrollable: find
          .descendant(
            of: find.byType(ProfileView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Un día antes'), findsOneWidget);
    expect(find.text('Una hora antes', skipOffstage: false), findsOneWidget);
    expect(find.text('Avisos de eventos cercanos'), findsNothing);
  });
}
