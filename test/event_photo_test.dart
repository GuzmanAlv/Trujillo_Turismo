import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/design.dart';
import 'package:trujillo_cultura/src/profile.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

void main() {
  testWidgets('Organizer editor previews the photo saved with a draft', (
    tester,
  ) async {
    final photo = base64Encode(
      File('assets/images/events/cascanueces-cover.webp').readAsBytesSync(),
    );
    final state = AppState(store: MemoryStore());
    await state.initialize();
    await state.demoLogin('Organizador');
    state.editorial.organizer = true;
    await tester.pumpWidget(
      MaterialApp(
        home: OrganizerView(state: state, draft: {'imageBase64': photo}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('event-photo-picker')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cambiar foto del evento'), findsOneWidget);
    final preview = tester.widget<EventArt>(find.byType(EventArt));
    expect(preview.imageBase64, photo);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });

  testWidgets('Unapproved user cannot open the event editor directly', (
    tester,
  ) async {
    final state = AppState(store: MemoryStore());
    await state.initialize();
    await state.demoLogin('Solicitante');
    await tester.pumpWidget(MaterialApp(home: OrganizerView(state: state)));
    await tester.pumpAndSettle();
    expect(find.byType(Form), findsNothing);
    expect(
      find.text('Tu solicitud debe estar aprobada para crear eventos.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
