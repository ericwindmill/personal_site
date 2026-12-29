import 'dart:ui';

import 'package:flutter/services.dart';

import 'sheet.dart';

/// How big one pixel of the art is on screen.
const pixel = 2.0;

/// The nearest edge between two pixels of the art.
double snap(double at) => (at / pixel).roundToDouble() * pixel;

/// Paint with hard edges, for things that line up with the pixels.
Paint flat(Color color) => Paint()
  ..color = color
  ..isAntiAlias = false;

/// The app's pictures, drawn by the code in `art/`.
class Art {
  Art._(this._sheet, this.clouds, this.smallClouds);

  static Future<Art> load() async => Art._(
    await _image('assets/sheet.png'),
    await _image('assets/clouds.png'),
    await _image('assets/clouds_small.png'),
  );

  static Future<Image> _image(String name) async {
    final bytes = await rootBundle.load(name);
    final codec = await instantiateImageCodec(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
    return (await codec.getNextFrame()).image;
  }

  final Image _sheet;
  final Image clouds;
  final Image smallClouds;

  /// Draws a picture from the sheet with its middle at [center], moved to the nearest pixel. White ones are meant to
  /// be tinted.
  void draw(Canvas canvas, String name, Offset center, {Color? tint, double opacity = 1}) {
    final (left, top, width, height, x, y) = sheetPlaces[name]!;
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = .none
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    if (tint != null) paint.colorFilter = ColorFilter.mode(tint, .modulate);
    canvas.drawImageRect(
      _sheet,
      Rect.fromLTWH(left, top, width, height),
      Rect.fromLTWH(snap(center.dx - x * pixel), snap(center.dy - y * pixel), width * pixel, height * pixel),
      paint,
    );
  }
}
