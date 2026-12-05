import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:trujillo_cultura/src/app.dart';
import 'package:trujillo_cultura/src/cultural_map_markers.dart';
import 'package:trujillo_cultura/src/event.dart';
import 'package:trujillo_cultura/src/map_view.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

class NearbyState extends AppState {
  NearbyState({this.fail = false}) : super(store: MemoryStore());
  final bool fail;
  int calls = 0;
  @override
  Future<String?> locate() async {
    calls++;
    if (fail) {
      throw StateError(
        'Activa el permiso de ubicación para ordenar los eventos.',
      );
    }
    latitude = -8.1116;
    longitude = -79.0287;
    notifyListeners();
    return 'Trujillo';
  }
}

CulturalEvent sample(String id, double offset) => CulturalEvent(
  id: id,
  title: id,
  category: 'Arte',
  venue: 'Trujillo',
  organizer: 'Cultura',
  description: 'Evento cultural',
  start: DateTime.now().add(const Duration(days: 2)),
  latitude: -8.1116 + offset,
  longitude: -79.0287,
  price: 0,
);
void main() {
  void mobile(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'Nearby requests location on entry, maps 5km and progressively lists farther events',
    (tester) async {
      mobile(tester);
      final state = NearbyState();
      await state.initialize();
      state.events = [
        sample('Lejano', .09),
        sample('Cercano', .01),
        sample('Medio', .035),
      ];
      await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
      await tester.pumpAndSettle();
      expect(state.calls, 0);
      await tester.tap(find.text('Cerca de mí'));
      await tester.pumpAndSettle();
      expect(state.calls, 1);
      expect(find.text('Usar mi ubicación'), findsNothing);
      expect(find.text('A menos de 5 km'), findsNothing);
      expect(find.text('2 eventos a 5 km de ti'), findsOneWidget);
      final controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      final initialCenter = controller.camera.center;
      await tester.dragFrom(
        tester.getCenter(find.byType(FlutterMap)) + const Offset(70, 0),
        const Offset(90, 20),
      );
      await tester.pumpAndSettle();
      final movedCenter = controller.camera.center;
      expect(movedCenter, isNot(initialCenter));
      state.notifyListeners();
      await tester.pumpAndSettle();
      expect(controller.camera.center, movedCenter);
      await tester.tap(find.byTooltip('Volver a mi ubicación'));
      await tester.pumpAndSettle();
      expect(controller.camera.center, initialCenter);
      final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(layer.markers, hasLength(3));
      expect(
        layer.markers.any(
          (m) => m.point.latitude == state.events.first.latitude,
        ),
        isFalse,
      );
      state.notifyListeners();
      await tester.pumpAndSettle();
      expect(state.calls, 1);
      final scrollable = find
          .descendant(
            of: find.byKey(const PageStorageKey('nearby-feed')),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      Future<void> reveal(String id) async {
        final target = find.byKey(ValueKey('nearby-event-$id'));
        for (var i = 0; i < 30 && target.evaluate().isEmpty; i++) {
          position.jumpTo(
            (position.pixels + 300).clamp(0, position.maxScrollExtent),
          );
          await tester.pumpAndSettle();
        }
        expect(target, findsOneWidget);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
      }

      await reveal('Cercano');
      await tester.pumpAndSettle();
      final nearestOffset = tester
          .state<ScrollableState>(scrollable)
          .position
          .pixels;
      await reveal('Lejano');
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(nearestOffset),
      );
      expect(find.text('Un poco más lejos'), findsOneWidget);
      expect(find.text('10.0 km de ti'), findsOneWidget);
      await tester.tap(find.text('Descubrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerca de mí'));
      await tester.pumpAndSettle();
      expect(state.calls, 2);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );
  testWidgets(
    'Missing location permission gives recovery without inventing nearby distances',
    (tester) async {
      mobile(tester);
      final state = NearbyState(fail: true);
      await state.initialize();
      state.events = [sample('Disponible', .01)];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MapView(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      expect(state.calls, 1);
      expect(
        find.text('Activa el permiso de ubicación para ordenar los eventos.'),
        findsOneWidget,
      );
      expect(find.text('Reintentar ubicación'), findsOneWidget);
      expect(find.textContaining('km de ti'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );
  testWidgets('Events sharing a location are separately selectable', (
    tester,
  ) async {
    mobile(tester);
    final state = NearbyState();
    await state.initialize();
    state.events = [sample('Evento A', .01), sample('Evento B', .01)];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MapView(state: state)),
      ),
    );
    await tester.pumpAndSettle();
    final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(layer.markers, hasLength(2));
    expect(layer.markers.first.point.latitude, state.events.first.latitude);
    expect(layer.markers.first.point.longitude, state.events.first.longitude);
    await tester.tap(find.byTooltip('2 eventos en este lugar'));
    await tester.pumpAndSettle();
    expect(find.text('Eventos en este lugar'), findsOneWidget);
    await tester.tap(find.text('Evento B'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EventDetail>(find.byType(EventDetail)).event.id,
      'Evento B',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  testWidgets('Google cultural markers render into PNGs for every category', (
    tester,
  ) async {
    final icons = await tester.runAsync(() async {
      final font = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await font.load();
      return CulturalMapMarkers.load();
    });
    expect(icons, hasLength(categories.length * 2 + 1));
    final icon =
        icons![CulturalMapMarkers.key('Música', false)]! as gm.BytesMapBitmap;
    expect(icon.byteData.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final path = '${Directory.systemTemp.path}/trama-cultural-marker.png';
    await tester.runAsync(() => File(path).writeAsBytes(icon.byteData));
  });
}
