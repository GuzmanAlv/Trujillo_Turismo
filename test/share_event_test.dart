import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/app.dart';
import 'package:trujillo_cultura/src/event.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

void main() {
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  testWidgets('Guest shares event through native sheet from card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    MethodCall? shared;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      shared = call;
      return 'dev.fluttercommunity.plus/share/dismissed';
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final state = AppState(store: MemoryStore());
    await state.initialize();
    final event = flyerEvents().firstWhere(
      (e) => e.id == 'cascanueces-sabado-2026',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EventCard(event: event, state: state),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.byTooltip('Compartir evento'));
    await tester.tap(find.byTooltip('Compartir evento'));
    await tester.pumpAndSettle();
    expect(shared?.method, 'share');
    final args = shared!.arguments as Map;
    expect(args['text'], contains(event.title));
    expect(args['text'], contains(event.venue));
    expect(args['text'], contains(event.priceLabel));
    expect(args['text'], contains(event.sourceUrl));
    expect(args['originWidth'], greaterThan(0));
    expect(find.text('Iniciar sesión'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  testWidgets('Sharing failure in detail gives a recoverable error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      throw PlatformException(code: 'unavailable');
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final state = AppState(store: MemoryStore());
    await state.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: EventDetail(event: flyerEvents().first, state: state),
      ),
    );
    await tester.ensureVisible(find.text('Compartir evento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir evento'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No se pudo abrir el menú para compartir. Inténtalo nuevamente.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
