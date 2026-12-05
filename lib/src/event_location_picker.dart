import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Coordinates are returned only after the organizer confirms the map pin.
class EventLocationPicker extends StatefulWidget {
  final LatLng? initialLocation;
  final LatLng? nearbyLocation;
  const EventLocationPicker({
    super.key,
    this.initialLocation,
    this.nearbyLocation,
  });

  @override
  State<EventLocationPicker> createState() => _EventLocationPickerState();
}

class _EventLocationPickerState extends State<EventLocationPicker> {
  LatLng? selected;
  GoogleMapController? controller;

  @override
  void initState() {
    super.initState();
    selected = widget.initialLocation;
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  void select(LatLng point) => setState(() => selected = point);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ubicación del evento')),
    body: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Toca el lugar del evento en el mapa. Puedes mantener pulsado el marcador y arrastrarlo para ajustar el punto.',
          ),
        ),
        Expanded(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target:
                  widget.initialLocation ??
                  widget.nearbyLocation ??
                  const LatLng(-8.1116, -79.0287),
              zoom: 16,
            ),
            onMapCreated: (value) => controller = value,
            onTap: select,
            onLongPress: select,
            mapToolbarEnabled: false,
            myLocationButtonEnabled: false,
            markers: {
              if (selected != null)
                Marker(
                  markerId: const MarkerId('event-location'),
                  position: selected!,
                  draggable: true,
                  onDragEnd: select,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                  infoWindow: const InfoWindow(title: 'Aquí será el evento'),
                ),
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  selected == null
                      ? 'Selecciona el punto exacto para continuar.'
                      : 'Punto seleccionado. Confirma que corresponde al lugar del evento.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: selected == null
                      ? null
                      : () => Navigator.pop(context, selected),
                  icon: const Icon(Icons.check),
                  label: const Text('Usar esta ubicación'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
