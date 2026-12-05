import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'app.dart';
import 'event.dart';
import 'state.dart';

class RouteResult {
  RouteResult(this.meters, this.seconds, this.points);
  final int meters, seconds;
  final List<gm.LatLng> points;
  factory RouteResult.fromJson(Map<String, dynamic> data) {
    final routes = data['routes'] as List? ?? [];
    if (routes.isEmpty) {
      throw StateError(
        'No hay una ruta disponible para este medio de transporte.',
      );
    }
    final r = Map<String, dynamic>.from(routes.first as Map);
    return RouteResult(
      (r['distanceMeters'] as num).round(),
      double.parse((r['duration'] as String).replaceAll('s', '')).ceil(),
      decodePolyline((r['polyline'] as Map)['encodedPolyline'] as String),
    );
  }
}

List<gm.LatLng> decodePolyline(String text) {
  final points = <gm.LatLng>[];
  int index = 0, lat = 0, lng = 0;
  int coordinate() {
    int shift = 0, result = 0, byte;
    do {
      if (index >= text.length || shift > 30) {
        throw const FormatException('Polilínea inválida');
      }
      byte = text.codeUnitAt(index++) - 63;
      if (byte < 0 || byte > 63) {
        throw const FormatException('Polilínea inválida');
      }
      result |= (byte & 31) << shift;
      shift += 5;
    } while (byte >= 32);
    return (result & 1) != 0 ? ~(result >> 1) : result >> 1;
  }

  while (index < text.length) {
    lat += coordinate();
    lng += coordinate();
    points.add(gm.LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}

class RoutesService {
  static const endpoint = String.fromEnvironment('ROUTES_API_URL');
  static const enabled = bool.fromEnvironment('ROUTES_ENABLED');
  Future<RouteResult> compute(
    AppState state,
    CulturalEvent event,
    String mode,
  ) async {
    final uri = Uri.tryParse(endpoint);
    if (!enabled || uri == null || uri.scheme != 'https') {
      throw StateError('Las rutas aún no están configuradas.');
    }
    if (!state.firebaseReady) {
      throw StateError('Conecta Firebase para calcular rutas.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError(
        'Inicia sesión para calcular una ruta dentro de TrujilloFest. También puedes abrir Google Maps.',
      );
    }
    if (state.latitude == null || state.longitude == null) await state.locate();
    final token = await user.getIdToken();
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'origin': {
              'latitude': state.latitude,
              'longitude': state.longitude,
            },
            'destination': {
              'latitude': event.latitude,
              'longitude': event.longitude,
            },
            'travelMode': mode,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw StateError(
        'No se pudo calcular la ruta. Inténtalo después o abre Google Maps.',
      );
    }
    return RouteResult.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}

class EventRouteView extends StatefulWidget {
  const EventRouteView({super.key, required this.state, required this.event});
  final AppState state;
  final CulturalEvent event;
  @override
  State<EventRouteView> createState() => _EventRouteViewState();
}

class _EventRouteViewState extends State<EventRouteView> {
  String mode = 'WALK';
  RouteResult? result;
  String? error;
  bool busy = false;
  Future<void> calculate() async {
    setState(() {
      busy = true;
      result = null;
      error = null;
    });
    try {
      final route = await RoutesService().compute(
        widget.state,
        widget.event,
        mode,
      );
      if (mounted) setState(() => result = route);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StateError
              ? e.message.toString()
              : 'No se pudo calcular la ruta. Revisa tu conexión y ubicación.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return Scaffold(
      appBar: AppBar(title: const Text('Cómo llegar')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            e.title.replaceAll('\n', ' '),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(e.venue),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'WALK', label: Text('A pie')),
              ButtonSegment(value: 'TRANSIT', label: Text('Transporte')),
            ],
            selected: {mode},
            onSelectionChanged: busy
                ? null
                : (v) => setState(() {
                    mode = v.first;
                    result = null;
                    error = null;
                  }),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : calculate,
            child: Text(busy ? 'Calculando…' : 'Calcular desde mi ubicación'),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(error!),
            ),
          if (result case final route?) ...[
            Text(
              '${(route.meters / 1000).toStringAsFixed(1)} km · ${(route.seconds / 60).ceil()} min',
            ),
            SizedBox(
              height: 360,
              child: gm.GoogleMap(
                initialCameraPosition: gm.CameraPosition(
                  target: route.points.isEmpty
                      ? gm.LatLng(e.latitude, e.longitude)
                      : route.points.first,
                  zoom: 13,
                ),
                polylines: {
                  gm.Polyline(
                    polylineId: const gm.PolylineId('route'),
                    points: route.points,
                    color: Colors.blue,
                    width: 5,
                  ),
                },
                markers: {
                  gm.Marker(
                    markerId: const gm.MarkerId('destination'),
                    position: gm.LatLng(e.latitude, e.longitude),
                  ),
                  if (route.points.isNotEmpty)
                    gm.Marker(
                      markerId: const gm.MarkerId('origin'),
                      position: route.points.first,
                    ),
                },
              ),
            ),
            const Text(
              'Recorrido estimado. Confirma las condiciones y disponibilidad antes de salir.',
            ),
          ],
          TextButton.icon(
            onPressed: () => openExternal(
              context,
              directionsFor(e, mode == 'WALK' ? 'walking' : 'transit'),
            ),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Abrir en Google Maps'),
          ),
        ],
      ),
    );
  }
}
