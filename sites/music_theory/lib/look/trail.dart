import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'art.dart';

/// Where something has just been, for the tail behind it.
class Trail {
  Trail(this.seconds);

  /// How long it takes a piece of the tail to fade.
  final double seconds;
  final List<({Offset at, double time})> _points = [];
  double _now = 0;

  bool get isEmpty => _points.isEmpty;

  void clear() => _points.clear();

  /// Lets time pass. [at] is where the thing is now, or null when it leaves no tail.
  void step(double elapsed, Offset? at) {
    _now += elapsed;
    _points.removeWhere((point) => _now - point.time > seconds);
    if (at != null && (_points.isEmpty || (_points.last.at - at).distance > .5)) _points.add((at: at, time: _now));
  }

  /// Draws stripes of [colors], [width] wide together, that break up into loose pixels towards the end.
  void paint(Canvas canvas, List<Color> colors, double width) {
    if (_points.length < 2) return;
    final dots = [for (final _ in colors) <double>[]];
    final across = (width / pixel).round();
    for (var i = _points.length - 1; i > 0; i--) {
      final (from, to) = (_points[i], _points[i - 1]);
      final way = to.at - from.at;
      final length = way.distance;
      final side = Offset(-way.dy, way.dx) / length;
      // The stripes keep their order on screen, whichever way it flies.
      final up = way.dx > 0 ? 1 : -1;
      for (var along = 0.0; along < length; along += pixel * .7) {
        final t = along / length;
        final fade = 1 - (_now - (from.time + (to.time - from.time) * t)) / seconds;
        final middle = from.at + way * t;
        for (var n = 0; n < across; n++) {
          final at = middle + side * (up * (n + .5 - across / 2) * pixel);
          final (x, y) = ((at.dx / pixel).floor(), (at.dy / pixel).floor());
          if (fade * 1.7 < _bayer[(y & 3) * 4 + (x & 3)]) continue;
          dots[n * colors.length ~/ across]
            ..add((x + .5) * pixel)
            ..add((y + .5) * pixel);
        }
      }
    }
    for (final (i, points) in dots.indexed) {
      canvas.drawRawPoints(.points, Float32List.fromList(points), flat(colors[i])..strokeWidth = pixel);
    }
  }
}

/// The order in which the pixels of a 4 by 4 square go out.
final _bayer = [
  for (final n in const [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]) (n + .5) / 16,
];

/// A curve made of pixels. [y] gives its height at each x.
void paintCurve(
  Canvas canvas,
  double from,
  double to,
  double Function(double x) y,
  Color color, {
  double height = pixel,
}) {
  final paint = flat(color);
  var last = snap(y(from));
  for (var x = snap(from); x < to; x += pixel) {
    final top = snap(y(x));
    canvas.drawRect(Rect.fromLTRB(x, min(top, last), x + pixel, max(top, last - pixel) + height), paint);
    last = top;
  }
}
