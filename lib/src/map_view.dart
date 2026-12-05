import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';
import 'app.dart';
import 'cultural_map_markers.dart';
import 'design.dart';
import 'event.dart';
import 'state.dart';

class MapView extends StatefulWidget {
  final AppState state;
  final bool active;
  const MapView({super.key, required this.state, this.active = true});
  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  static const radiusKm = 5.0;
  String? selectedId, category, locationError, markerError;
  bool locating = false, mapReady = false;
  final mapController = MapController();
  gm.GoogleMapController? googleMapController;
  Map<String, gm.BitmapDescriptor> icons = {};
  bool get useGoogleMaps =>
      AppState.mapsEnabled &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;
  bool get hasLocation =>
      widget.state.latitude != null && widget.state.longitude != null;
  LatLng get center => hasLocation
      ? LatLng(widget.state.latitude!, widget.state.longitude!)
      : const LatLng(-8.1116, -79.0287);
  LatLngBounds get bounds {
    final latDelta = radiusKm / 111.32;
    final lngDelta =
        radiusKm /
        (111.32 *
            math.cos(center.latitude * math.pi / 180).abs().clamp(.01, 1));
    return LatLngBounds(
      LatLng(
        (center.latitude - latDelta).clamp(-90, 90),
        (center.longitude - lngDelta).clamp(-180, 180),
      ),
      LatLng(
        (center.latitude + latDelta).clamp(-90, 90),
        (center.longitude + lngDelta).clamp(-180, 180),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    widget.state.addListener(stateChanged);
    if (useGoogleMaps) loadMarkers();
    if (widget.active) scheduleLocation();
  }

  @override
  void didUpdateWidget(covariant MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(stateChanged);
      widget.state.addListener(stateChanged);
    }
    if (widget.active &&
        (!oldWidget.active || oldWidget.state != widget.state)) {
      scheduleLocation();
    }
  }

  void stateChanged() {
    if (mounted) setState(() {});
  }

  void scheduleLocation() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && widget.active) locate();
  });
  Future<void> loadMarkers() async {
    try {
      final loaded = await CulturalMapMarkers.load();
      if (mounted) setState(() => icons = loaded);
    } catch (_) {
      if (mounted) {
        setState(
          () => markerError =
              'No se pudieron cargar los iconos del mapa. Puedes consultar las publicaciones de abajo.',
        );
      }
    }
  }

  Future<void> locate() async {
    if (locating) return;
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      await widget.state.locate();
      if (!mounted) return;
      await centerMap();
    } catch (e) {
      if (mounted) {
        setState(
          () => locationError = e is StateError
              ? e.message.toString()
              : 'No pudimos obtener tu ubicación. Revisa el permiso y la conexión.',
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> centerMap() async {
    if (!mounted || !widget.active || !hasLocation || !mapReady) return;
    final b = bounds;
    try {
      if (useGoogleMaps) {
        await googleMapController?.animateCamera(
          gm.CameraUpdate.newLatLngBounds(
            gm.LatLngBounds(
              southwest: gm.LatLng(b.south, b.west),
              northeast: gm.LatLng(b.north, b.east),
            ),
            28,
          ),
        );
      } else {
        mapController.fitCamera(
          CameraFit.bounds(bounds: b, padding: const EdgeInsets.all(24)),
        );
      }
    } catch (_) {
      // A controller may be disposed while changing tabs; keep the event list usable.
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(stateChanged);
    googleMapController?.dispose();
    mapController.dispose();
    super.dispose();
  }

  Widget map(List<CulturalEvent> events) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: SizedBox(
      height: 350,
      child: Stack(
        children: [
          if (useGoogleMaps)
            gm.GoogleMap(
              initialCameraPosition: gm.CameraPosition(
                target: gm.LatLng(center.latitude, center.longitude),
                zoom: 12,
              ),
              onMapCreated: (controller) {
                googleMapController = controller;
                mapReady = true;
                centerMap();
              },
              mapToolbarEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              circles: {
                if (hasLocation)
                  gm.Circle(
                    circleId: const gm.CircleId('nearby-radius'),
                    center: gm.LatLng(center.latitude, center.longitude),
                    radius: 5000,
                    fillColor: terra.withValues(alpha: .07),
                    strokeColor: terra.withValues(alpha: .5),
                    strokeWidth: 2,
                  ),
              },
              markers: {
                for (final e in events)
                  if (icons[CulturalMapMarkers.key(
                        e.category,
                        selectedId == e.id,
                      )]
                      case final icon?)
                    gm.Marker(
                      markerId: gm.MarkerId(e.id),
                      position: gm.LatLng(e.latitude, e.longitude),
                      icon: icon,
                      anchor: const Offset(.5, .95),
                      infoWindow: gm.InfoWindow(
                        title: e.title.replaceAll('\n', ' '),
                        snippet: e.venue,
                      ),
                      onTap: () => setState(() => selectedId = e.id),
                    ),
                if (hasLocation)
                  if (icons['location'] case final icon?)
                    gm.Marker(
                      markerId: const gm.MarkerId('my-location'),
                      position: gm.LatLng(center.latitude, center.longitude),
                      icon: icon,
                      anchor: const Offset(.5, .5),
                      infoWindow: const gm.InfoWindow(title: 'Tu ubicación'),
                    ),
              },
            )
          else
            FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 12,
                onMapReady: () {
                  mapReady = true;
                  centerMap();
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'pe.trujillo.cultura.trujillo_cultura',
                ),
                CircleLayer(
                  circles: [
                    if (hasLocation)
                      CircleMarker(
                        point: center,
                        radius: 5000,
                        useRadiusInMeter: true,
                        color: terra.withValues(alpha: .07),
                        borderColor: terra.withValues(alpha: .5),
                        borderStrokeWidth: 2,
                      ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    for (final e in events)
                      Marker(
                        point: LatLng(e.latitude, e.longitude),
                        width: 44,
                        height: 44,
                        child: IconButton.filled(
                          tooltip: e.title.replaceAll('\n', ' '),
                          style: IconButton.styleFrom(
                            backgroundColor: selectedId == e.id ? ink : terra,
                          ),
                          onPressed: () => setState(() => selectedId = e.id),
                          icon: Icon(
                            categoryIcons[categories
                                .indexOf(e.category)
                                .clamp(0, categoryIcons.length - 1)],
                            size: 22,
                            color: selectedId == e.id ? gold : Colors.white,
                          ),
                        ),
                      ),
                    if (hasLocation)
                      Marker(
                        point: center,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: terra,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          if (!useGoogleMaps)
            const Positioned(
              right: 8,
              bottom: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.white70),
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10),
                  ),
                ),
              ),
            ),
          if (locating)
            const Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final events = filterEvents(s.events, category: category);
    double distance(CulturalEvent e) =>
        e.distanceFrom(s.latitude!, s.longitude!);
    if (hasLocation) {
      events.sort((a, b) {
        final comparison = distance(a).compareTo(distance(b));
        return comparison != 0 ? comparison : a.start.compareTo(b.start);
      });
    }
    final nearCount = hasLocation
        ? events.where((e) => distance(e) <= radiusKm).length
        : 0;
    final mapEvents = hasLocation
        ? events.where((e) => distance(e) <= radiusKm).toList()
        : <CulturalEvent>[];
    return CustomScrollView(
      key: const PageStorageKey('nearby-feed'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('La ciudad es tu escenario'),
                const SizedBox(height: 10),
                Text(
                  'Cultura cerca de ti',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Primero, tus planes a 5 km. Sigue bajando para descubrir encuentros cada vez más lejos.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 20),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Todos'),
                        selected: category == null,
                        onSelected: (_) => setState(() => category = null),
                      ),
                      const SizedBox(width: 8),
                      for (final c in categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(c),
                            selected: category == c,
                            onSelected: (_) => setState(
                              () => category = category == c ? null : c,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                map(mapEvents),
                const SizedBox(height: 12),
                if (locating)
                  const Text(
                    'Buscando eventos cerca de ti…',
                    style: TextStyle(color: muted),
                  ),
                if (locationError != null) ...[
                  Text(
                    hasLocation
                        ? '$locationError Mostramos las distancias desde tu última ubicación disponible.'
                        : locationError!,
                    style: const TextStyle(color: muted),
                  ),
                  TextButton(
                    onPressed: locating ? null : locate,
                    child: const Text('Reintentar ubicación'),
                  ),
                ] else if (!hasLocation && !locating)
                  const Text(
                    'Necesitamos tu ubicación para calcular las distancias.',
                    style: TextStyle(color: muted),
                  ),
                if (markerError != null)
                  Text(markerError!, style: const TextStyle(color: muted)),
                const SizedBox(height: 8),
                const Text(
                  'Los marcadores son aproximados. Confirma el lugar con el organizador.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 22),
                Text(
                  hasLocation
                      ? '$nearCount eventos a 5 km de ti'
                      : 'Eventos disponibles',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (hasLocation && nearCount == 0)
                  const Padding(
                    padding: EdgeInsets.only(top: 12, bottom: 12),
                    child: Text(
                      'No hay eventos a 5 km. Aquí puedes explorar los que están más lejos.',
                    ),
                  ),
                if (events.isEmpty)
                  const EmptyState(
                    title: 'Pronto habrá nuevos encuentros',
                    body:
                        'No hay eventos para esta categoría. Prueba con otra.',
                  ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final e = events[index];
              final km = hasLocation ? distance(e) : null;
              final startsFarther =
                  km != null &&
                  km > radiusKm &&
                  (index == 0 || distance(events[index - 1]) <= radiusKm);
              return Column(
                key: ValueKey('nearby-event-${e.id}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (startsFarther)
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 16),
                      child: Text(
                        'Un poco más lejos',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  if (km != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 16,
                            color: terra,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${km.toStringAsFixed(1)} km de ti',
                            style: const TextStyle(
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  EventCard(event: e, state: s),
                  const SizedBox(height: 20),
                ],
              );
            }, childCount: events.length),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}
