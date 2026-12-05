import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'design.dart';
import 'event.dart';

/// Render once per isolate, rather than rasterizing an icon for every event.
class CulturalMapMarkers {
  static Future<Map<String, gm.BitmapDescriptor>>? _cached;
  static Future<Map<String, gm.BitmapDescriptor>> load() => _cached ??= _load();
  static String key(String category, bool selected) => '$category:$selected';
  static Future<Map<String, gm.BitmapDescriptor>> _load() async {
    final result = <String, gm.BitmapDescriptor>{};
    for (var i = 0; i < categories.length; i++) {
      for (final selected in [false, true]) {
        result[key(categories[i], selected)] = await _event(
          categoryIcons[i],
          selected,
        );
      }
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(3);
    canvas.drawCircle(
      const Offset(16, 16),
      14,
      Paint()..color = terra.withValues(alpha: .18),
    );
    canvas.drawCircle(const Offset(16, 16), 8, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(16, 16), 6, Paint()..color = terra);
    result['location'] = await _bitmap(recorder, 32, 32);
    return result;
  }

  static Future<gm.BitmapDescriptor> _event(
    IconData icon,
    bool selected,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(3);
    final pointer = Path()
      ..moveTo(18, 40)
      ..lineTo(24, 53)
      ..lineTo(30, 40)
      ..close();
    final color = selected ? ink : terra;
    canvas.drawPath(pointer, Paint()..color = color);
    canvas.drawCircle(const Offset(24, 24), 22, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(24, 24), 20, Paint()..color = color);
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 25,
          color: selected ? gold : Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(24 - painter.width / 2, 24 - painter.height / 2),
    );
    painter.dispose();
    return _bitmap(recorder, 48, 56);
  }

  static Future<gm.BitmapDescriptor> _bitmap(
    ui.PictureRecorder recorder,
    int width,
    int height,
  ) async {
    final picture = recorder.endRecording();
    final image = await picture.toImage(width * 3, height * 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    if (data == null) {
      throw StateError('No se pudo crear el marcador cultural.');
    }
    return gm.BitmapDescriptor.bytes(
      data.buffer.asUint8List(),
      width: width.toDouble(),
      height: height.toDouble(),
    );
  }
}
