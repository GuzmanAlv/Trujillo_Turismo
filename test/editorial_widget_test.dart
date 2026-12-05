import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/editorial.dart';
import 'package:trujillo_cultura/src/editorial_views.dart';
import 'package:trujillo_cultura/src/profile.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

void main() {
  testWidgets('Administrator sees the review entry near the top of profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState(store: MemoryStore());
    await state.initialize();
    await state.demoLogin('Admin');
    state.editorial.admin = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileView(state: state)),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.text('Administración');
    expect(entry, findsOneWidget);
    expect(tester.getTopLeft(entry).dy, lessThan(700));
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text('Solicitudes de organizador'), findsOneWidget);
    state.dispose();
  });

  testWidgets('Only approved organizers can create events and send drafts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemoryStore();
    final state = AppState(store: store);
    await state.initialize();
    await state.demoLogin('Ana');
    await state.applyAsOrganizer({'organization': 'Cultura Norte'});
    await tester.pumpWidget(
      MaterialApp(home: OrganizerDashboardView(state: state)),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Enviar a revisión'), findsNothing);
    expect(find.text('Crear borrador de evento'), findsNothing);
    final admin = EditorialRepository(store);
    await admin.refresh('admin', isAdmin: true);
    await admin.review('Ana', application: true, approve: true);
    await state.refreshEditorial();
    await tester.pumpAndSettle();
    expect(find.text('Organizador aprobado'), findsOneWidget);
    expect(find.text('Crear borrador de evento'), findsOneWidget);
    await state.saveDraft({
      'title': 'Festival de arte',
      'organizer': 'Cultura Norte',
      'description': 'Programa',
      'category': 'Arte',
      'venue': 'Plaza',
      'start': DateTime.now()
          .add(const Duration(days: 3))
          .toUtc()
          .toIso8601String(),
      'latitude': -8.11,
      'longitude': -79.02,
      'price': 0,
      'imageBase64': 'aW1hZ2U=',
    });
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Enviar a revisión'));
    await tester.tap(find.byTooltip('Enviar a revisión'));
    await tester.pumpAndSettle();
    expect(state.drafts.single['status'], 'pending');
    expect(find.byTooltip('Enviar a revisión'), findsNothing);
    await tester.pumpWidget(MaterialApp(home: AdminView(state: state)));
    await tester.pumpAndSettle();
    expect(find.text('Acceso exclusivo para administradores.'), findsOneWidget);
    expect(find.text('Publicar'), findsNothing);
    state.dispose();
  });
}
