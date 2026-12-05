import 'event.dart';

/// Multiple activities at one venue share a pin at their actual coordinates.
List<List<CulturalEvent>> groupEventsByLocation(List<CulturalEvent> events) {
  final groups = <String, List<CulturalEvent>>{};
  for (final event in events) {
    final key =
        '${event.latitude.toStringAsFixed(5)}:${event.longitude.toStringAsFixed(5)}';
    (groups[key] ??= []).add(event);
  }
  return groups.values
      .map((group) => group..sort((a, b) => a.start.compareTo(b.start)))
      .toList();
}
