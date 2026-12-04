import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trujillo_cultura/src/app.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

class GoogleState extends AppState {
  GoogleState({this.accept = true, this.fail = false})
    : super(store: MemoryStore());
  final bool accept, fail;
  int attempts = 0;
  @override
  bool get googleSignInAvailable => true;
  @override
  Future<bool> authenticateGoogle() async {
    attempts++;
    if (fail) throw StateError('No pudimos entrar con Google.');
    if (!accept) return false;
    name = 'Ana';
    interestsChosen = true;
    notifyListeners();
    return true;
  }
}

void main() {
  for (final accept in [true, false]) {
    testWidgets('Google login bypasses password form, accepted=$accept', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = GoogleState(accept: accept);
      await state.initialize();
      await tester.pumpWidget(TramaApp(state: state));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('auth-google')));
      await tester.tap(find.byKey(const Key('auth-google')));
      await tester.pumpAndSettle();
      expect(state.attempts, 1);
      expect(find.text('Escribe un correo válido'), findsNothing);
      expect(state.loggedIn, accept);
      expect(
        find.text('Iniciar sesión'),
        accept ? findsNothing : findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });
  }
  testWidgets('Google errors stay on login and allow another attempt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = GoogleState(fail: true);
    await state.initialize();
    await tester.pumpWidget(TramaApp(state: state));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('auth-google')));
    await tester.tap(find.byKey(const Key('auth-google')));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos entrar con Google.'), findsOneWidget);
    expect(state.loggedIn, isFalse);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('auth-google')))
          .onPressed,
      isNotNull,
    );
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
