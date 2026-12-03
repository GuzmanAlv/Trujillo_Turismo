import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';
import 'app.dart';
import 'design.dart';
import 'event.dart';
import 'state.dart';

class MapView extends StatefulWidget {
  final AppState state;
  const MapView({super.key, required this.state});
  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  String? selectedId;
  bool locating = false, nearOnly = false;
  String? category;
  final mapController = MapController();
  gm.GoogleMapController? googleMapController;
  bool get useGoogleMaps =>
      AppState.mapsEnabled &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  @override
  void dispose() {
    googleMapController?.dispose();
    mapController.dispose();
    super.dispose();
  }

  Future<void> locate() async {
    setState(() => locating = true);
    try {
      await widget.state.locate();
      if (useGoogleMaps) {
        final controller = googleMapController;
        if (controller != null) {
          await controller.animateCamera(
            gm.CameraUpdate.newLatLngZoom(
              gm.LatLng(widget.state.latitude!, widget.state.longitude!),
              14,
            ),
          );
        }
      } else {
        mapController.move(
          LatLng(widget.state.latitude!, widget.state.longitude!),
          14,
        );
      }
      if (mounted) setState(() => nearOnly = true);
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is StateError
              ? e.message.toString()
              : 'No pudimos obtener tu ubicación. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final events = filterEvents(
      s.events,
      category: category,
      lat: s.latitude,
      lng: s.longitude,
      radius: nearOnly ? 5 : null,
    );
    if (s.latitude != null) {
      events.sort(
        (a, b) => a
            .distanceFrom(s.latitude!, s.longitude!)
            .compareTo(b.distanceFrom(s.latitude!, s.longitude!)),
      );
    }
    final selected =
        events.where((e) => e.id == selectedId).firstOrNull ??
        events.firstOrNull;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Eyebrow('La ciudad es tu escenario'),
        const SizedBox(height: 10),
        Text(
          'Cultura cerca de ti',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        const Text(
          'Encuentra un nuevo plan a la vuelta de la esquina.',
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
                    onSelected: (_) =>
                        setState(() => category = category == c ? null : c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 350,
            child: Stack(
              children: [
                if (useGoogleMaps)
                  gm.GoogleMap(
                    initialCameraPosition: const gm.CameraPosition(
                      target: gm.LatLng(-8.1116, -79.0287),
                      zoom: 13,
                    ),
                    onMapCreated: (controller) =>
                        googleMapController = controller,
                    mapType: gm.MapType.normal,
                    mapToolbarEnabled: false,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    markers: {
                      for (final e in events)
                        gm.Marker(
                          markerId: gm.MarkerId(e.id),
                          position: gm.LatLng(e.latitude, e.longitude),
                          infoWindow: gm.InfoWindow(
                            title: e.title.replaceAll('\n', ' '),
                            snippet: e.venue,
                          ),
                          icon: gm.BitmapDescriptor.defaultMarkerWithHue(
                            selected?.id == e.id
                                ? gm.BitmapDescriptor.hueAzure
                                : gm.BitmapDescriptor.hueRed,
                          ),
                          onTap: () => setState(() => selectedId = e.id),
                        ),
                      if (s.latitude != null && s.longitude != null)
                        gm.Marker(
                          markerId: const gm.MarkerId('my-location'),
                          position: gm.LatLng(s.latitude!, s.longitude!),
                          infoWindow: const gm.InfoWindow(
                            title: 'Tu ubicación',
                          ),
                          icon: gm.BitmapDescriptor.defaultMarkerWithHue(
                            gm.BitmapDescriptor.hueBlue,
                          ),
                        ),
                    },
                  )
                else
                  FlutterMap(
                    mapController: mapController,
                    options: const MapOptions(
                      initialCenter: LatLng(-8.1116, -79.0287),
                      initialZoom: 13,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'pe.trujillo.cultura.trujillo_cultura',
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
                                  backgroundColor: selected?.id == e.id
                                      ? terra
                                      : ink,
                                ),
                                onPressed: () =>
                                    setState(() => selectedId = e.id),
                                icon: Icon(
                                  categoryIcons[categories
                                      .indexOf(e.category)
                                      .clamp(0, categoryIcons.length - 1)],
                                  size: 19,
                                ),
                              ),
                            ),
                          if (s.latitude != null && s.longitude != null)
                            Marker(
                              point: LatLng(s.latitude!, s.longitude!),
                              width: 38,
                              height: 38,
                              child: const Icon(
                                Icons.my_location,
                                color: Colors.blue,
                                size: 32,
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
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              onPressed: locating ? null : locate,
              icon: locating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location, size: 18),
              label: Text(locating ? 'Buscando…' : 'Usar mi ubicación'),
            ),
            FilterChip(
              label: const Text('A menos de 5 km'),
              selected: nearOnly,
              onSelected: (v) {
                if (v && s.latitude == null) {
                  locate();
                } else {
                  setState(() => nearOnly = v);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          useGoogleMaps
              ? 'Google Maps necesita internet. Los marcadores son aproximados; confirma el lugar con el organizador.'
              : 'Mapa con conexión a internet. Los marcadores son aproximados; confirma el lugar con el organizador.',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 22),
        Text(
          '${events.length} encuentros por descubrir',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 14),
        if (events.isEmpty)
          const EmptyState(
            title: 'Exploremos un poco más lejos',
            body:
                'No hay eventos dentro de este radio. Desactiva el filtro de 5 km para ver todos.',
          ),
        if (selected != null) EventCard(event: selected, state: s),
        for (final e in events.where((e) => e.id != selected?.id))
          ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFEDE8DC),
              child: Icon(
                categoryIcons[categories
                    .indexOf(e.category)
                    .clamp(0, categoryIcons.length - 1)],
                color: terra,
              ),
            ),
            title: Text(
              e.title.replaceAll('\n', ' '),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            subtitle: Text(
              '${shortDate(e.start)} · ${s.latitude == null ? e.venue : '${e.distanceFrom(s.latitude!, s.longitude!).toStringAsFixed(1)} km'}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showEvent(context, e, s),
          ),
      ],
    );
  }
}
