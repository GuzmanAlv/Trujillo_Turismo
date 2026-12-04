import 'dart:convert';
import 'dart:io';

import '../lib/src/event.dart';

String peruIso(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}T'
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}:'
    '${value.second.toString().padLeft(2, '0')}-05:00';

void main() {
  final flyers = flyerEvents();
  if (flyers.length != 11 || flyers.map((e) => e.id).toSet().length != 11) {
    throw StateError('Se esperaban 11 eventos de flyers con ID único.');
  }
  final records = <String, Map<String, Object?>>{};
  for (final event in flyers) {
    if (event.imageAsset == null || !File(event.imageAsset!).existsSync()) {
      throw StateError('Falta la portada de ${event.id}.');
    }
    records[event.id] = {
      'title': event.title,
      'category': event.category,
      'venue': event.venue,
      'organizer': event.organizer,
      'description': event.description,
      'start': peruIso(event.start),
      if (event.endsAt != null) 'endsAt': peruIso(event.endsAt!),
      'latitude': event.latitude,
      'longitude': event.longitude,
      'price': event.price,
      'priceKnown': event.priceKnown,
      'startingPrice': event.startingPrice,
      'approximateLocation': event.approximateLocation,
      'imageAsset': event.imageAsset,
      'source': event.source,
      'sourceUrl': event.sourceUrl,
      'published': true,
    };
  }
  stdout.write(jsonEncode(records));
}
