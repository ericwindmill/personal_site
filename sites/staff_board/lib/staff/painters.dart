import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../look/trail.dart';
import '../music/engraving.dart';
import '../music/landing.dart';
import '../music/score.dart';
import 'controller.dart';
import 'layout.dart';

/// The art for a staff with this much room between its lines.
int _size(double space) => space ~/ pixel;

/// The color of a note's letter, unless that would give it away.
Color _pitchColor(StaffController controller, Note note) => controller.isNamed(note.id) ? pitchColor(note.step) : cream;

void _text(Canvas canvas, String text, Offset center, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: .ltr,
  )..layout();
  painter.paint(canvas, center - painter.size.center(.zero));
  painter.dispose();
}

/// Where the parts of a note go, on whole pixels.
class _NoteShape {
  _NoteShape(this.value, Offset at, {required this.space, required double tip, this.place = 1})
    : center = Offset((at.dx / pixel).floor() * pixel + 1, at.dy.roundToDouble()),
      isUp = tip < 0 {
    final width = space >= 18 ? 2 * pixel : pixel;
    final side = (.6 * space / pixel).round() * pixel;
    final left = center.dx - 1 + (isUp ? side : -side);
    final end = snap(center.dy + tip);
    stem = Rect.fromLTRB(left, min(end, center.dy), left + width, max(end, center.dy));
  }

  /// Around the head and the stem.
  Rect get bounds => Rect.fromCenter(center: center, width: 1.6 * space, height: 1.1 * space).expandToInclude(stem);

  final NoteValue value;
  final double space;
  final int place;
  final Offset center;
  final bool isUp;
  late final Rect stem;

  double get tip => isUp ? stem.top : stem.bottom;

  /// A head on a line has its middle on a pixel, and one in a space has it between two.
  String _head(String part) {
    final kind = switch (value) {
      .whole => 'whole',
      .half || .dottedHalf => 'half',
      _ => 'full',
    };
    return '$kind.${center.dy.round().isOdd ? 'line' : 'space'}$part.${_size(space)}';
  }

  /// Keeps the note apart from whatever is behind it.
  void paintEdge(Canvas canvas, Art art, Color color) {
    art.draw(canvas, _head('.edge'), center, tint: color);
    if (value != .whole) canvas.drawRect(stem.inflate(pixel), flat(color));
  }

  void paint(Canvas canvas, Art art, {required Color color, required Color stemColor, bool flag = true}) {
    if (value != .whole) canvas.drawRect(stem, flat(stemColor));
    if (value == .eighth && flag) {
      final name = isUp ? 'flagUp' : 'flagDown';
      art.draw(canvas, '$name.${_size(space)}', Offset(stem.left + pixel, tip), tint: stemColor);
    }
    art.draw(canvas, _head(''), center, tint: color);
    if (value == .dottedHalf || value == .dottedQuarter) {
      // Dots sit in a space, never on a line.
      final size = space >= 14 ? 3 * pixel : 2 * pixel;
      final at = center + Offset(1.3 * space, place.isEven ? -.5 * space : 0);
      canvas.drawRect(Rect.fromLTWH(snap(at.dx - size / 2), snap(at.dy - size / 2), size, size), flat(color));
    }
  }
}

/// Draws the sign in front of a note, to the left of its head.
void _paintSign(
  Canvas canvas,
  Art art,
  Sign sign,
  Offset head,
  double space, {
  required int place,
  required Color color,
  bool isLit = false,
}) {
  // Clear of the line through or under notes that are off the staff.
  final hasLedger = place <= -2 || place >= 10;
  final at = Offset(head.dx - (hasLedger ? 1.75 : 1.4) * space, head.dy);
  final edge = '${sign.name}.edge.${_size(space)}';
  if (isLit) _paintShine(canvas, art, edge, at);
  art
    ..draw(canvas, edge, at, tint: sky)
    ..draw(canvas, '${sign.name}.${_size(space)}', at, tint: color);
}

/// Lights up a shape all around, which fades on the way out.
void _paintShine(Canvas canvas, Art art, String edge, Offset at) {
  for (final reach in [4, 3, 2]) {
    for (var i = 0; i < 8; i++) {
      final way = Offset.fromDirection(i * pi / 4, reach * pixel);
      art.draw(canvas, edge, at + Offset(snap(way.dx), snap(way.dy)), tint: gold, opacity: .09);
    }
  }
}

/// The lines, clefs, bar lines and time signature: everything that never moves.
class EmptyStaffPainter extends CustomPainter {
  const EmptyStaffPainter(
    this.layout,
    this.art, {
    this.hidesMeter = false,
    this.lit = const {},
    this.signature = .none,
    this.isKeyLit = false,
  });

  final StaffLayout layout;
  final Art art;

  /// Whether there is a question mark in place of the time signature.
  final bool hidesMeter;

  /// The clefs that light up, while the star talks about them.
  final Set<Clef> lit;

  final KeySignature signature;

  /// Whether the key signature lights up.
  final bool isKeyLit;

  @override
  void paint(Canvas canvas, Size size) {
    final s = layout.space;
    final line = flat(staffLine);
    for (var row = 0; row < layout.rows; row++) {
      final right = snap(layout.isPlain ? layout.plainEnd : layout.lead + layout.barsIn(row) * layout.barWidth);
      for (final clef in layout.clefs) {
        for (var place = 0; place <= 8; place += 2) {
          final y = layout.y(place, row, clef);
          canvas.drawRect(Rect.fromLTRB(0, y - 1, right, y + 1), line);
        }
      }
      final (top, bottom) = (layout.y(8, row) - 1, layout.y(0, row, layout.clefs.last) + 1);
      for (var bar = layout.isPlain ? layout.bars : 1; bar <= layout.barsIn(row); bar++) {
        final x = layout.isPlain ? right : snap(layout.lead + bar * layout.barWidth);
        final isEnd = !layout.isPlain && row == layout.rows - 1 && bar == layout.barsIn(row);
        canvas.drawRect(
          Rect.fromLTRB(x - (isEnd ? 3 : 1) * pixel, top, x, bottom),
          line,
        );
      }
      for (final clef in layout.clefs) {
        // Each is drawn from the line that it is named after: G or F.
        final (name, at) = switch (clef) {
          .treble => ('clef', Offset(1.8 * s, layout.y(2, row, clef))),
          .bass => ('bassClef', Offset(1.7 * s, layout.y(6, row, clef))),
        };
        _paintInk(canvas, name, at, isLit: lit.contains(clef));
        for (final (index, place) in signature.placesOn(clef).indexed) {
          final at = Offset(layout.keyX(index), layout.y(place, row, clef));
          _paintInk(canvas, signature.sign.name, at, isLit: isKeyLit);
        }
      }
      if (layout.clefs.length > 1) {
        canvas.drawRect(Rect.fromLTRB(0, top, pixel, bottom), line);
        _paintBrace(canvas, top, bottom);
      }
    }
    if (!layout.hasSignature) return;
    for (final clef in layout.clefs) {
      if (hidesMeter) {
        _text(
          canvas,
          '?',
          Offset(layout.meterX, layout.y(4, 0, clef)),
          TextStyle(fontFamily: 'Jersey 15', fontSize: 4 * s, height: 1, color: gold),
        );
        continue;
      }
      _paintInk(canvas, 'digit${layout.meter.beats}', Offset(layout.meterX, layout.y(8, 0, clef)));
      _paintInk(canvas, 'digit4', Offset(layout.meterX, layout.y(4, 0, clef)));
    }
  }

  /// Joins the two staves of a piano, to the left of their lines.
  void _paintBrace(Canvas canvas, double top, double bottom) {
    final s = layout.space;
    final middle = snap((top + bottom) / 2);
    final paint = flat(cream);
    for (var y = snap(top); y < bottom; y += pixel) {
      // From 0 at the point in the middle to 1 at both ends.
      final along = ((y - middle).abs() / (bottom - middle)).clamp(0.0, 1.0);
      final curl = along < .5 ? 1 - .5 * pow(sin(along * pi), .6) : .5 * pow(sin(along * pi), .6);
      final thick = max(1, (.34 * s * sin(along * pi) / pixel).round()) * pixel;
      canvas.drawRect(Rect.fromLTWH(snap(-(.15 + .8 * curl) * s - thick / 2), y, thick, pixel), paint);
    }
  }

  void _paintInk(Canvas canvas, String name, Offset at, {bool isLit = false}) {
    final edge = '$name.edge.${_size(layout.space)}';
    if (isLit) _paintShine(canvas, art, edge, at);
    art
      ..draw(canvas, edge, at, tint: sky)
      ..draw(canvas, '$name.${_size(layout.space)}', at, tint: isLit ? gold : cream);
  }

  @override
  bool shouldRepaint(EmptyStaffPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.hidesMeter != hidesMeter ||
      oldDelegate.signature != signature ||
      oldDelegate.isKeyLit != isKeyLit ||
      !setEquals(oldDelegate.lit, lit);
}

/// Everything on the staff that can move.
class MusicPainter extends CustomPainter {
  MusicPainter(this.controller, this.art) : super(repaint: controller.frames);

  final StaffController controller;
  final Art art;

  StaffLayout get _layout => controller.layout;

  bool _isOverflowing(int id) => switch (controller.drag) {
    Drag(hasMoved: true, :final overflowing) => overflowing.contains(id),
    _ => false,
  };

  /// While the music plays, notes wait in the dark until the star has passed them.
  bool _isLit(Piece piece) => (controller.playhead ?? double.infinity) >= piece.start;

  (Color head, Color stem) _colors(Piece piece) {
    final color = _pitchColor(controller, piece.note);
    if (controller.isHeld(piece.note.id)) return (Color.lerp(sky, color, .55)!, Color.lerp(sky, cream, .45)!);
    if (!_isLit(piece)) return (Color.lerp(color, const Color(0xFF77719C), .5)!, const Color(0xFFB7AFD6));
    return (color, cream);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final engraving = controller.engraving;
    final s = _layout.space;

    if (_layout.isPlain) {
      for (final step in controller.setup.lit) {
        final (:place, :clef) = _on(step);
        _paintLane(canvas, 0, place, clef, pitchColor(step));
      }
      _paintNames(canvas);
    } else {
      for (final rest in engraving.rests) {
        _paintRest(canvas, rest);
      }
    }
    controller.setup.count == .shown ? _paintBeats(canvas) : _paintLetters(canvas);
    if (controller.setup.showsSteps) _paintSteps(canvas);
    if (controller.drag case Drag(hasMoved: true, :final landing?, :final isRefused, :final note)) {
      final row = _layout.rowOf(min(landing.start, controller.score.capacity - 1));
      _paintLane(canvas, row, note.place, note.clef, _pitchColor(controller, note));
      _paintLanding(canvas, landing, note, isRefused ? bad : gold);
    }
    if (controller.isPlaying) _paintConstellation(canvas);

    final shapes = {
      for (final piece in engraving.pieces)
        piece: _NoteShape(
          piece.value,
          controller.sprite(piece).at,
          space: s,
          tip: controller.sprite(piece).tip,
          place: piece.note.place,
        ),
    };
    for (final MapEntry(key: piece, value: shape) in shapes.entries) {
      shape.paintEdge(canvas, art, _isOverflowing(piece.note.id) ? bad : sky);
    }

    // Beams and ties are drawn between wherever their notes are in this frame, so they never come loose.
    final beamed = <Piece>{};
    for (final (a, b) in engraving.beams) {
      beamed.addAll([a, b]);
      _paintBeam(canvas, shapes[a]!, shapes[b]!, _colors(a).$2);
    }
    for (final (i, piece) in engraving.pieces.indexed) {
      if (piece.isLast) continue;
      final next = engraving.pieces[i + 1];
      _paintTie(canvas, controller.sprite(piece), controller.sprite(next), _colors(piece).$2);
    }
    if (controller.showsSelection || controller.asked.isNotEmpty) {
      final ids = controller.asked.isNotEmpty ? controller.asked : {controller.selected?.id};
      final chosen = shapes.entries.where((entry) => ids.contains(entry.key.note.id));
      for (final MapEntry(value: shape) in chosen) {
        _paintCorners(canvas, shape.bounds.inflate(.6 * s));
      }
    }
    for (final MapEntry(key: piece, value: shape) in shapes.entries) {
      final (color, stemColor) = _colors(piece);
      final place = piece.note.place;
      // Ledger lines, measured from the head.
      for (final line in [for (var l = -2; l >= place; l -= 2) l, for (var l = 10; l <= place; l += 2) l]) {
        final y = snap(shape.center.dy + (place - line) / 2 * s - 1);
        final reach = snap(1.05 * s);
        canvas.drawRect(
          Rect.fromLTRB(shape.center.dx - 1 - reach, y, shape.center.dx + 1 + reach, y + pixel),
          flat(stemColor),
        );
      }
      shape.paint(canvas, art, color: color, stemColor: stemColor, flag: !beamed.contains(piece));
      if (piece.index > 0) continue;
      if (engraving.signs[piece.note.id] case final sign?) {
        final isLit = controller.setup.litSigns.contains(sign);
        _paintSign(canvas, art, sign, shape.center, s, place: place, color: isLit ? gold : color, isLit: isLit);
      }
    }
  }

  /// Marks the note that keys work on.
  void _paintCorners(Canvas canvas, Rect around) {
    final box = Rect.fromLTRB(snap(around.left), snap(around.top), snap(around.right), snap(around.bottom));
    final arm = _layout.space < 14 ? 3 * pixel : 5 * pixel;
    final thick = _layout.space < 18 ? pixel : 2 * pixel;
    final paint = flat(gold);
    for (final x in [box.left, box.right]) {
      for (final y in [box.top, box.bottom]) {
        final (inX, inY) = (x == box.left ? 1 : -1, y == box.top ? 1 : -1);
        canvas
          ..drawRect(Rect.fromPoints(Offset(x, y), Offset(x + inX * arm, y + inY * thick)), paint)
          ..drawRect(Rect.fromPoints(Offset(x, y), Offset(x + inX * thick, y + inY * arm)), paint);
      }
    }
  }

  /// Notes the star has passed glow, and dotted lines join them up.
  void _paintConstellation(Canvas canvas) {
    final playhead = controller.playhead!;
    final s = _layout.space;
    final lit = controller.engraving.pieces.where(_isLit).toList();
    for (final piece in lit) {
      final isSounding = playhead < piece.start + piece.value.ticks;
      art.draw(
        canvas,
        'glow.${_size(s)}',
        controller.sprite(piece).at,
        tint: _pitchColor(controller, piece.note),
        opacity: isSounding ? 1 : .7,
      );
    }
    final dots = flat(const Color(0xFFFFF3C0));
    // Both hands have their own, when they play together.
    final lines = controller.score.isTogether
        ? [
            for (final clef in _layout.clefs) [...lit.where((piece) => piece.note.clef == clef)],
          ]
        : [lit];
    for (final (one, other) in [
      for (final line in lines)
        for (var i = 1; i < line.length; i++) (line[i - 1], line[i]),
    ]) {
      final (from, to) = (controller.sprite(one).at, controller.sprite(other).at);
      final way = to - from;
      if (_layout.rowOf(one.start) != _layout.rowOf(other.start) || way.distance < 5 * s) continue;
      for (var along = 1.7 * s; along < way.distance - 1.5 * s; along += 4 * pixel) {
        final at = from + way * (along / way.distance);
        canvas.drawRect(Rect.fromLTWH(snap(at.dx), snap(at.dy), 2 * pixel, pixel), dots);
      }
    }
    if (playhead >= controller.score.capacity) return;
    final row = _layout.rowOf(playhead.floor());
    final x = snap(_layout.xAt(playhead));
    for (var y = snap(_layout.y(9, row)); y < _layout.y(-2, row, _layout.clefs.last); y += 2 * pixel) {
      canvas.drawRect(Rect.fromLTWH(x, y, pixel, pixel), flat(gold));
    }
  }

  void _paintRest(Canvas canvas, Rest rest) {
    final s = _layout.space;
    final x = rest.isWholeBar
        ? _layout.barLeft(rest.start ~/ _layout.meter.ticks) + _layout.barWidth / 2
        : _layout.x(rest.start);
    final row = _layout.rowOf(rest.start);
    final y = _layout.y(4, row, rest.clef);
    final fade = controller.restFade(rest);
    if (rest.value == .whole || rest.value == .half) {
      final height = (.5 * s / pixel).round() * pixel;
      final left = snap(x - .65 * s);
      // A whole rest hangs from its line, and a half rest sits on one.
      final top = rest.value == .whole ? _layout.y(6, row, rest.clef) + 1 : y - 1 - height;
      canvas.drawRect(
        Rect.fromLTRB(left, top, left + snap(1.3 * s), top + height),
        flat(restColor.withValues(alpha: fade)),
      );
      return;
    }
    final name = rest.value == .quarter ? 'quarterRest' : 'eighthRest';
    art
      ..draw(canvas, '$name.edge.${_size(s)}', Offset(x, y), tint: sky, opacity: fade)
      ..draw(canvas, '$name.${_size(s)}', Offset(x, y), tint: restColor, opacity: fade);
  }

  /// A number below the staff for every beat, in the color of the note that lasts through it. They count through the
  /// bar, or through each note where there are no bars. The "and" halfway through a beat is a sign. While the music
  /// plays, the beat it is at stands out.
  void _paintBeats(Canvas canvas) {
    final s = _layout.space;
    final score = controller.shown;
    final playhead = controller.playhead;
    final step = controller.setup.countsHalves ? 1 : ticksPerBeat;
    for (var tick = 0; tick < score.capacity; tick += step) {
      final note = score.notes.where((note) => note.start <= tick && tick < note.end).firstOrNull;
      if (note == null && _layout.isPlain) continue;
      final from = _layout.isPlain ? note!.start : tick ~/ score.meter.ticks * score.meter.ticks;
      final isNow = playhead == null || playhead >= tick && playhead < tick + step;
      final isHalf = (tick - from).isOdd;
      final color = note == null
          ? restColor
          // The beats belong to both hands.
          : score.isTogether
          ? cream
          : _pitchColor(controller, note);
      _text(
        canvas,
        isHalf ? '&' : '${(tick - from) ~/ ticksPerBeat + 1}',
        Offset(_layout.x(tick), _layout.belowY(_layout.rowOf(tick))),
        TextStyle(
          fontFamily: 'Jersey 15',
          fontSize: isHalf ? 1.5 * s : 2 * s,
          height: 1,
          color: isNow ? color : Color.lerp(sky, color, .4),
        ),
      );
    }
  }

  /// The letters of notes, below their staff.
  void _paintLetters(Canvas canvas) {
    final s = _layout.space;
    for (final piece in controller.engraving.pieces) {
      if (piece.index > 0 || !controller.setup.labeled.contains(piece.note.id)) continue;
      _text(
        canvas,
        piece.note.letter,
        Offset(controller.sprite(piece).at.dx, _layout.lettersY(_layout.rowOf(piece.start), piece.note.clef)),
        TextStyle(fontFamily: 'Jersey 15', fontSize: 2 * s, height: 1, color: pitchColor(piece.note.step)),
      );
    }
  }

  /// Says between each two notes whether they are a whole step (W) or a half step (H) apart.
  void _paintSteps(Canvas canvas) {
    final s = _layout.space;
    final notes = controller.score.notes;
    for (var i = 1; i < notes.length; i++) {
      final (from, to) = (notes[i - 1], notes[i]);
      final isHalf = (to.midi - from.midi).abs() == 1;
      _text(
        canvas,
        isHalf ? 'H' : 'W',
        Offset((_layout.x(from.start) + _layout.x(to.start)) / 2, _layout.stepsY(_layout.rowOf(from.start))),
        TextStyle(fontFamily: 'Jersey 15', fontSize: 1.8 * s, height: 1, color: isHalf ? gold : soft),
      );
    }
  }

  /// The line or space for a pitch. With two staves, middle C goes with the top one.
  ({int place, Clef clef}) _on(int step) {
    final clef = step < middleC ? _layout.clefs.last : _layout.clefs.first;
    return (place: step - clef.bottom, clef: clef);
  }

  /// The letters of lines and spaces, after the end of the staff.
  void _paintNames(Canvas canvas) {
    final s = _layout.space;
    for (final step in controller.setup.names) {
      final (:place, :clef) = _on(step);
      _text(
        canvas,
        pitchName(step)[0],
        Offset(_layout.nameX(place), _layout.y(place, 0, clef) - 1),
        TextStyle(fontFamily: 'Jersey 15', fontSize: 1.6 * s, height: 1, color: pitchColor(step)),
      );
    }
  }

  /// Lights up a line or a space all the way across. For the note in the hand, that shows on both sides of a finger.
  void _paintLane(Canvas canvas, int row, int place, Clef clef, Color color) {
    final y = _layout.y(place, row, clef);
    final right = snap(_layout.isPlain ? _layout.plainEnd : _layout.lead + _layout.barsIn(row) * _layout.barWidth);
    final reach = place.isEven ? 2 * pixel + 1 : _layout.space / 2 - 1;
    canvas.drawRect(Rect.fromLTRB(0, y - reach, right, y + reach), flat(color.withValues(alpha: .32)));
    if (place.isEven) canvas.drawRect(Rect.fromLTRB(0, y - 1, right, y + 1), flat(color));
  }

  /// A dashed line for an insert, and a tint over what gets filled or replaced.
  void _paintLanding(Canvas canvas, Landing landing, Note note, Color color) {
    if (landing.kind == .home || landing.start >= controller.score.capacity) return;
    final s = _layout.space;
    final row = _layout.rowOf(landing.start);
    final (top, bottom) = (snap(_layout.y(9, row)), snap(_layout.y(-1, row)));
    final x = _layout.x(landing.start);
    if (landing.kind == .insert) {
      final left = snap(x - 1.2 * s);
      for (var y = top; y < bottom; y += 4 * pixel) {
        canvas.drawRect(Rect.fromLTWH(left, y, pixel, 2 * pixel), flat(color));
      }
      return;
    }
    final perBar = _layout.meter.ticks;
    final length = min(note.value.ticks, perBar - landing.start % perBar);
    final box = Rect.fromLTRB(snap(x - 1.1 * s), top, snap(x + (length - 1) * _layout.slot + 1.1 * s), bottom);
    canvas.drawRect(box, flat(color.withValues(alpha: .16)));
  }

  void _paintBeam(Canvas canvas, _NoteShape a, _NoteShape b, Color color) {
    final (from, to) = (a.stem.left, b.stem.right);
    final height = max(2, (.45 * _layout.space / pixel).round()) * pixel;
    final drop = a.isUp ? 0.0 : -height;
    double y(double x) => (a.tip + (b.tip - a.tip) * ((x - from) / (to - from)).clamp(0, 1)) + drop;
    paintCurve(canvas, from, to, y, color, height: height);
  }

  void _paintTie(Canvas canvas, Sprite a, Sprite b, Color color) {
    final s = _layout.space;
    // On the other side of the head from the stem.
    final side = a.toTip < 0 ? 1 : -1;
    void arc(double x1, double x2, double y1, double y2) {
      final bend = side * (.45 * s + min((x2 - x1).abs() * .04, .5 * s));
      double y(double x) {
        final t = ((x - x1) / (x2 - x1)).clamp(0, 1);
        return y1 + (y2 - y1) * t + side * .8 * s + bend * 4 * t * (1 - t);
      }

      paintCurve(canvas, x1, x2, y, color);
    }

    if ((a.toAt.dy - b.toAt.dy).abs() < 1) return arc(a.at.dx + .3 * s, b.at.dx - .3 * s, a.at.dy, b.at.dy);
    arc(a.at.dx + .3 * s, _layout.width, a.at.dy, a.at.dy);
    arc(_layout.lead - .4 * s, b.at.dx - .3 * s, b.at.dy, b.at.dy);
  }

  @override
  bool shouldRepaint(MusicPainter oldDelegate) => oldDelegate.controller != controller;
}

/// What is painted over the whole page rather than in the staff, measured from the staff's corner.
abstract class _PagePainter extends CustomPainter {
  _PagePainter(this.controller, this.art, this.staffOffset) : super(repaint: controller.frames);

  final StaffController controller;
  final Art art;

  /// Where the staff is in what this paints over.
  final Offset Function() staffOffset;

  void moveToStaff(Canvas canvas) {
    final origin = staffOffset();
    canvas.translate(origin.dx, origin.dy);
  }

  @override
  bool shouldRepaint(_PagePainter oldDelegate) => oldDelegate.controller != controller;
}

/// The rainbows behind the star and the note in the hand. They go under the music, so it stays easy to read.
class TailPainter extends _PagePainter {
  TailPainter(super.controller, super.art, super.staffOffset);

  @override
  void paint(Canvas canvas, Size size) {
    if (controller.flightTrail.isEmpty && controller.dragTrail.isEmpty) return;
    moveToStaff(canvas);
    final s = controller.layout.space;
    controller.flightTrail.paint(canvas, rainbow, 1.7 * s);
    controller.dragTrail.paint(canvas, rainbow, 1.4 * s);
  }
}

/// The star, the note in the hand, and one that was just thrown away.
class AbovePainter extends _PagePainter {
  AbovePainter(super.controller, super.art, super.staffOffset, {required this.isSmall, required this.isLow});

  /// Whether the star has little room.
  final bool isSmall;

  /// Whether the star talks right above the staff. Names stay out of its way.
  final bool isLow;

  @override
  void paint(Canvas canvas, Size size) {
    moveToStaff(canvas);
    final s = controller.layout.space;
    if (controller.flight case final flight?) {
      art.draw(canvas, 'fly.${_size(s)}', flight.at);
    } else if (controller.home?.call() case final home?) {
      art.draw(canvas, isSmall ? 'teach.5' : 'teach.9', home);
    }
    if (controller.gone case final gone?) _paintShootingStar(canvas, gone.at, gone.progress);

    if (controller.drag case final drag? when drag.hasMoved) _paintHeld(canvas, drag);
    if (controller.named case final named?) _paintName(canvas, size, named);
  }

  /// The letter of a note on a tag above it, clear of a finger.
  void _paintName(Canvas canvas, Size size, ({Pitch pitch, Offset at, double opacity}) named) {
    final s = controller.layout.space;
    final letter = letterOf(named.pitch.step, named.pitch.alter);
    final color = pitchColor(named.pitch.step);
    final more = letter.length > 1 ? 12.0 : 0.0;
    final tag = s < 18 ? Size(36 + more, 40) : Size(44 + more, 48);
    final origin = staffOffset();
    var at = named.at - Offset(0, 3.5 * s + tag.height / 2 + 8);
    // Where there is no room above, it makes way to the side.
    final short = tag.height / 2 + (isLow ? origin.dy - 6 : 4) - (at.dy + origin.dy);
    if (short > 0) {
      final side = named.at.dx + origin.dx < size.width - 90 ? 1 : -1;
      at += Offset(side * min(3 * short, tag.width / 2 + s + 12), short);
    }
    final box = Rect.fromCenter(center: at, width: tag.width, height: tag.height);
    canvas
      ..saveLayer(box.inflate(4 * pixel), Paint()..color = Color.fromRGBO(0, 0, 0, named.opacity))
      ..translate(snap(box.left), snap(box.top));
    const PixelBox((fill: sky, edge: sky, line: null)).paintOn(canvas, (Offset.zero & tag).inflate(pixel));
    PixelBox((fill: color, edge: Color.lerp(color, sky, .45)!, line: null)).paint(canvas, tag);
    _text(
      canvas,
      letter,
      Offset(tag.width / 2, tag.height / 2 - 2),
      TextStyle(fontFamily: 'Jersey 15', fontSize: tag.height * .85, height: 1, color: darkInk),
    );
    canvas.restore();
  }

  void _paintHeld(Canvas canvas, Drag drag) {
    final s = controller.layout.space;
    final isOff = drag.landing == null;
    final shape = _NoteShape(drag.note.value, drag.at, space: s, tip: drag.note.place < 4 ? -3.5 * s : 3.5 * s);
    shape
      ..paintEdge(canvas, art, sky)
      ..paint(
        canvas,
        art,
        color: isOff ? restColor : _pitchColor(controller, drag.note),
        stemColor: isOff ? restColor : cream,
      );
    if (controller.engraving.signs[drag.note.id] case final sign?) {
      _paintSign(
        canvas,
        art,
        sign,
        shape.center,
        s,
        place: drag.note.place,
        color: isOff ? restColor : _pitchColor(controller, drag.note),
      );
    }

    // A ring of pixels that fills up until the hold is long enough to replace. It waits a moment, so passing by
    // doesn't flash it.
    const wait = .12;
    if (drag.held case final held? when held > wait) {
      final progress = (held - wait) / (StaffController.holdTime - wait);
      const count = 20;
      for (var i = 0; i < count * progress; i++) {
        final at = shape.center + Offset.fromDirection(2 * pi * i / count - pi / 2, 1.9 * s);
        canvas.drawRect(Rect.fromLTWH(snap(at.dx - pixel), snap(at.dy - pixel), 2 * pixel, 2 * pixel), flat(gold));
      }
    }
  }

  /// It falls down to the left, with a tail that burns out.
  void _paintShootingStar(Canvas canvas, Offset from, double progress) {
    final way = Offset.fromDirection(pi - .5, 260);
    final head = from + way * progress;
    final fade = 1 - progress;
    final tail = Trail(1)
      ..step(0, head - way * min(progress, .45))
      ..step(.95 - .4 * fade, head);
    tail.paint(canvas, const [Color(0xFFFFE894), Color(0xFFFFB36B)], 3 * pixel);
    art.draw(canvas, 'comet', head, opacity: min(1, fade * 3));
  }
}

/// The night behind the page: a few faint stars, and clouds along the bottom.
class SkyPainter extends CustomPainter {
  const SkyPainter(this.art, this.staff);

  final Art art;

  /// Where the staff is. It gets no stars, because they look like dots on the notes.
  final Rect Function() staff;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(7);
    final staff = this.staff();
    // One star for every so much sky, and never so bright that one could be taken for part of the music.
    for (var i = 0; i < 3000 * 2000 / 14000; i++) {
      final at = Offset(snap(random.nextDouble() * 3000), snap(random.nextDouble() * 2000));
      final color = const [Color(0xFF8F78D8), Color(0xFFC9BDE8), Color(0xFF6FC8A8)][i % 3];
      final light = .22 + random.nextDouble() * .3;
      if (at.dx < size.width && at.dy < size.height && !staff.contains(at)) {
        canvas.drawRect(at & const Size.square(pixel), flat(color.withValues(alpha: light)));
      }
    }
    final clouds = size.width < 600 || size.height < 480 ? art.smallClouds : art.clouds;
    final (width, height) = (clouds.width * pixel, clouds.height * pixel);
    final paint = Paint()
      ..filterQuality = .none
      ..isAntiAlias = false;
    for (var x = 0.0; x < size.width; x += width) {
      canvas.drawImageRect(
        clouds,
        Rect.fromLTWH(0, 0, clouds.width.toDouble(), clouds.height.toDouble()),
        Rect.fromLTWH(x, snap(size.height) - height, width, height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SkyPainter oldDelegate) => false;
}

/// A note in the palette, with its head near the bottom.
class NoteIconPainter extends CustomPainter {
  const NoteIconPainter(this.value, this.art, this.space);

  final NoteValue value;
  final Art art;
  final double space;

  @override
  void paint(Canvas canvas, Size size) {
    final isDotted = value == .dottedHalf || value == .dottedQuarter;
    final at = Offset(size.width / 2 - (isDotted ? .5 : .2) * space, snap(size.height - .7 * space) + 1);
    _NoteShape(value, at, space: space, tip: -3.3 * space).paint(canvas, art, color: cream, stemColor: cream);
  }

  @override
  bool shouldRepaint(NoteIconPainter oldDelegate) => oldDelegate.value != value || oldDelegate.space != space;
}
