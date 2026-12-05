import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:trujillo_cultura/src/event_location_picker.dart';
import 'package:trujillo_cultura/src/profile.dart';
import 'package:trujillo_cultura/src/state.dart';
import 'memory_store.dart';

// Render the native surface without network requests or an Android emulator.
class _MapPlatform extends GoogleMapsFlutterPlatform {
  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) => const SizedBox.expand();
}

class _OrganizerState extends AppState {
  _OrganizerState() : super(store: MemoryStore());
  Map<String, dynamic>? savedDraft;
  @override
  Future<void> saveDraft(Map<String, dynamic> draft) async =>
      savedDraft = draft;
}

void main() {
  setUp(() {
    final previous = GoogleMapsFlutterPlatform.instance;
    GoogleMapsFlutterPlatform.instance = _MapPlatform();
    addTearDown(() => GoogleMapsFlutterPlatform.instance = previous);
  });

  testWidgets('Selecting and dragging the pin requires explicit confirmation', (
    tester,
  ) async {
    LatLng? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<LatLng>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EventLocationPicker(),
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Usar esta ubicación');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    var map = tester.widget<GoogleMap>(find.byType(GoogleMap));
    expect(map.markers, isEmpty);
    map.onTap!(const LatLng(-8.12, -79.03));
    await tester.pump();
    map = tester.widget<GoogleMap>(find.byType(GoogleMap));
    expect(map.markers.single.draggable, isTrue);
    map.markers.single.onDragEnd!(const LatLng(-8.125, -79.035));
    await tester.pump();
    expect(result, isNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, const LatLng(-8.125, -79.035));
  });

  testWidgets(
    'Editor preserves a cancelled location and saves the confirmed pin',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = _OrganizerState();
      await state.initialize();
      await state.demoLogin('Organizador');
      state.editorial.organizer = true;
      addTearDown(state.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: OrganizerView(
            state: state,
            draft: {
              'id': 'draft-map',
              'title': 'Festival',
              'organizer': 'Cultura',
              'venue': 'Plaza de Armas',
              'description': 'Programa cultural',
              'category': 'Arte',
              'price': 0,
              'start': DateTime.now()
                  .add(const Duration(days: 3))
                  .toIso8601String(),
              'latitude': -8.11,
              'longitude': -79.02,
              'imageBase64': base64Encode(
                File(
                  'assets/images/events/cascanueces-cover.webp',
                ).readAsBytesSync(),
              ),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final choose = find.byKey(const Key('event-location-picker'));
      await tester.scrollUntilVisible(
        choose,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Latitud'), findsNothing);
      expect(find.textContaining('Longitud'), findsNothing);
      await Scrollable.ensureVisible(tester.element(choose), alignment: .4);
      await tester.pumpAndSettle();
      await tester.tap(choose);
      await tester.pumpAndSettle();
      var map = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(map.markers.single.position, const LatLng(-8.11, -79.02));
      map.onTap!(const LatLng(-8.15, -79.05));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(choose), alignment: .4);
      await tester.pumpAndSettle();
      await tester.tap(choose);
      await tester.pumpAndSettle();
      map = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(map.markers.single.position, const LatLng(-8.11, -79.02));
      map.onTap!(const LatLng(-8.13, -79.04));
      await tester.pump();
      await tester.tap(find.text('Usar esta ubicación'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Guardar borrador'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Guardar borrador')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar borrador'));
      await tester.pumpAndSettle();
      expect(state.savedDraft?['id'], 'draft-map');
      expect(state.savedDraft?['latitude'], -8.13);
      expect(state.savedDraft?['longitude'], -79.04);
      expect(state.savedDraft?['venue'], 'Plaza de Armas');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
