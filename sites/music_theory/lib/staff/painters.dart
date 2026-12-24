import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../music/engraving.dart';
import '../music/landing.dart';
import '../music/score.dart';
import 'controller.dart';
import 'layout.dart';

const ink = Color(0xFF1B1B1B);
const accent = Color(0xFF1F5EFF);
const bad = Color(0xFFD42A2A);
const _restGray = Color(0xFF777777);

/// Solid rather than see-through, so the stem doesn't show through the head.
final _ghost = Color.lerp(Colors.white, accent, .5)!;

/// From the middle of a note head to the side its stem is on, in spaces.
const _stemSide = .58;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = .stroke
  ..strokeWidth = width;

/// Reads the part of the SVG path language these drawings use: M, C, L and z, with absolute numbers.
Path _path(String data) {
  final path = Path();
  for (final command in RegExp('([MCLz])([^MCLz]*)').allMatches(data)) {
    final n = [for (final number in RegExp(r'-?\d*\.?\d+').allMatches(command[2]!)) double.parse(number[0]!)];
    switch (command[1]) {
      case 'M':
        path.moveTo(n[0], n[1]);
      case 'L':
        path.lineTo(n[0], n[1]);
      case 'C':
        path.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
      case 'z':
        path.close();
    }
  }
  return path;
}

final _flag = _path('M0 0C.1 .95 1.25 1.2 .8 2.9C.95 1.9 .4 1.5 0 1.3z');
final _quarterRest = _path(
  'M-.3 -1.5L.4 -.6C.05 -.2 .05 0 .5 .65C-.1 .4 -.35 .75 .1 1.4C-.75 .95 -.65 .2 0 .3L-.45 -.35C0 -.7 0 -1 -.3 -1.5z',
);
final _eighthRest = _path('M-.3 -.33C.1 -.2 .3 -.35 .42 -.55L0 1L.16 1L.68 -.85L.56 -.85C.4 -.6 .1 -.4 -.12 -.55z')
  ..addOval(Rect.fromCircle(center: const Offset(-.3, -.6), radius: .27));
final _clef = _path(
  'M.12 .45C-.45 .4 -.42 -.5 .15 -.52C.95 -.5 1.05 .95 .08 1C-1.35 1 -1.5 -.75 -.5 -1.65'
  'C.3 -2.4 .72 -2.9 .62 -3.75C.55 -4.4 .22 -4.35 .02 -3.85C-.22 -3.2 .02 -2.2 .15 -1.4L.55 1.55C.65 2.45 -.3 2.55 -.45 2',
);

void _text(Canvas canvas, String text, Offset center, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: .ltr,
  )..layout();
  painter.paint(canvas, center - painter.size.center(.zero));
  painter.dispose();
}

/// Draws a note with the middle of its head at 0, 0.
void paintNote(
  Canvas canvas,
  NoteValue value, {
  required double space,
  required double tip,
  Color color = ink,
  MaskFilter? blur,
  bool flag = true,
  int step = 1,
}) {
  final s = space;
  final fill = Paint()
    ..color = color
    ..maskFilter = blur;

  void oval(double width, double height, double degrees, Paint paint) {
    canvas.save();
    canvas.rotate(degrees * pi / 180);
    canvas.drawOval(Rect.fromCenter(center: .zero, width: width * s, height: height * s), paint);
    canvas.restore();
  }

  if (value == .whole) {
    final hole = Matrix4.rotationZ(-35 * pi / 180);
    canvas.drawPath(
      Path.combine(
        .difference,
        Path()..addOval(Rect.fromCenter(center: .zero, width: 1.64 * s, height: s)),
        (Path()..addOval(Rect.fromCenter(center: .zero, width: .56 * s, height: .84 * s))).transform(hole.storage),
      ),
      fill,
    );
  } else {
    final isUp = tip < 0;
    final stemX = (isUp ? _stemSide : -_stemSide) * s;
    canvas.drawLine(
      Offset(stemX, (isUp ? -.15 : .15) * s),
      Offset(stemX, tip),
      _stroke(color, .13 * s)..maskFilter = blur,
    );
    if (value.ticks >= NoteValue.half.ticks) {
      oval(1.12, .68, -24, _stroke(color, .2 * s)..maskFilter = blur);
    } else {
      oval(1.32, .92, -22, fill);
    }
    if (value == .eighth && flag) {
      canvas.save();
      canvas.translate(stemX - .06 * s, tip);
      canvas.scale(s, isUp ? s : -s);
      canvas.drawPath(_flag, fill);
      canvas.restore();
    }
  }
  // Dots sit in a space, never on a line.
  if (value == .dottedHalf || value == .dottedQuarter) {
    canvas.drawCircle(Offset(1.15 * s, step.isEven ? -.5 * s : 0), .2 * s, fill);
  }
}

/// The lines, clefs, bar lines and time signature: everything that never moves.
class EmptyStaffPainter extends CustomPainter {
  const EmptyStaffPainter(this.layout);

  final StaffLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final s = layout.space;
    const gray = Color(0xFF8A8A8A);
    for (var row = 0; row < layout.rows; row++) {
      final right = layout.lead + layout.barsIn(row) * layout.barWidth;
      for (var step = 0; step <= 8; step += 2) {
        final y = layout.y(step, row);
        canvas.drawLine(Offset(0, y), Offset(right, y), _stroke(gray, 1.2));
      }
      for (var bar = 1; bar <= layout.barsIn(row); bar++) {
        final x = layout.lead + bar * layout.barWidth;
        final isEnd = row == layout.rows - 1 && bar == layout.barsIn(row);
        canvas.drawLine(Offset(x, layout.y(8, row)), Offset(x, layout.y(0, row)), _stroke(gray, isEnd ? 4 : 1.5));
      }
      canvas.save();
      canvas.translate(1.9 * s, layout.y(2, row));
      canvas.scale(s);
      canvas.drawPath(_clef, _stroke(ink, .2)..strokeCap = .round);
      canvas.drawCircle(const Offset(-.27, 1.95), .22, Paint()..color = ink);
      canvas.restore();
    }
    final numbers = TextStyle(fontFamily: 'Roboto', fontSize: 2.75 * s, height: 1, fontWeight: .bold, color: ink);
    _text(canvas, '${layout.meter.beats}', Offset(4.6 * s, layout.y(6, 0)), numbers);
    _text(canvas, '4', Offset(4.6 * s, layout.y(2, 0)), numbers);
  }

  @override
  bool shouldRepaint(EmptyStaffPainter oldDelegate) => oldDelegate.layout != layout;
}

/// Everything on the staff that can move.
class MusicPainter extends CustomPainter {
  MusicPainter(this.controller) : super(repaint: controller.frames);

  final StaffController controller;

  StaffLayout get _layout => controller.layout;

  Color _color(int id) {
    final drag = controller.drag;
    if (drag != null && drag.hasMoved && drag.overflowing.contains(id)) return bad;
    return controller.isHeld(id) ? _ghost : ink;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final engraving = controller.engraving;
    final s = _layout.space;

    _paintCounts(canvas);
    for (final rest in engraving.rests) {
      _paintRest(canvas, rest);
    }
    if (controller.drag case Drag(hasMoved: true, :final landing?, :final isRefused, :final note)) {
      _paintLanding(canvas, landing, note, isRefused ? bad : accent);
    }

    if (controller.playhead case final playhead? when playhead < controller.score.capacity) {
      final row = _layout.rowOf(playhead.floor());
      final x = _layout.xAt(playhead);
      canvas.drawLine(Offset(x, _layout.y(11, row)), Offset(x, _layout.y(-3, row)), _stroke(accent, 2));
    }

    // Beams and ties are drawn between wherever their notes are in this frame, so they never come loose.
    final beamed = <String>{};
    for (final (a, b) in engraving.beams) {
      beamed.addAll([a.key, b.key]);
      _paintBeam(canvas, controller.sprite(a), controller.sprite(b), _color(a.note.id));
    }
    for (final (i, piece) in engraving.pieces.indexed) {
      if (piece.isLast) continue;
      _paintTie(
        canvas,
        controller.sprite(piece),
        controller.sprite(engraving.pieces[i + 1]),
        _color(piece.note.id),
      );
    }
    for (final piece in engraving.pieces) {
      final sprite = controller.sprite(piece);
      final step = piece.note.step;
      final playhead = controller.playhead;
      final isSounding = playhead != null && playhead >= piece.start && playhead < piece.start + piece.value.ticks;
      final color = isSounding ? accent : _color(piece.note.id);
      canvas.save();
      canvas.translate(sprite.at.dx, sprite.at.dy);
      // Ledger lines, measured from the head.
      for (final line in [for (var l = -2; l >= step; l -= 2) l, for (var l = 10; l <= step; l += 2) l]) {
        final y = (step - line) / 2 * s;
        canvas.drawLine(Offset(-1.1 * s, y), Offset(1.1 * s, y), _stroke(color, 1.3));
      }
      paintNote(
        canvas,
        piece.value,
        space: s,
        tip: sprite.tip,
        color: color,
        flag: !beamed.contains(piece.key),
        step: step,
      );
      canvas.restore();
    }
  }

  void _paintCounts(Canvas canvas) {
    if (controller.countsFade == 0) return;
    for (final (bar, ticks) in controller.shown.filled.indexed) {
      final isFull = ticks == _layout.meter.ticks;
      _text(
        canvas,
        '${beats(ticks)} of ${_layout.meter.beats}',
        Offset(
          _layout.barLeft(bar) + _layout.barWidth / 2,
          (bar ~/ _layout.barsPerRow + 1) * _layout.rowHeight - 1.1 * _layout.space,
        ),
        TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13,
          fontWeight: isFull ? .bold : .normal,
          color: (isFull ? ink : const Color(0xFF666666)).withValues(alpha: controller.countsFade),
        ),
      );
    }
  }

  void _paintRest(Canvas canvas, Rest rest) {
    final s = _layout.space;
    final x = rest.isWholeBar
        ? _layout.barLeft(rest.start ~/ _layout.meter.ticks) + _layout.barWidth / 2
        : _layout.x(rest.start);
    final paint = Paint()..color = _restGray.withValues(alpha: controller.restFade(rest));
    canvas.save();
    canvas.translate(x, _layout.y(4, _layout.rowOf(rest.start)));
    canvas.scale(s);
    switch (rest.value) {
      case .whole:
        canvas.drawRect(const Rect.fromLTWH(-.65, -1, 1.3, .55), paint);
      case .half:
        canvas.drawRect(const Rect.fromLTWH(-.65, -.55, 1.3, .55), paint);
      case .quarter:
        canvas.drawPath(_quarterRest, paint);
      case _:
        canvas.drawPath(_eighthRest, paint);
    }
    canvas.restore();
  }

  /// A dashed line for an insert, and a tint over what gets filled or replaced.
  void _paintLanding(Canvas canvas, Landing landing, Note note, Color color) {
    if (landing.kind == .home || landing.start >= controller.score.capacity) return;
    final s = _layout.space;
    final row = _layout.rowOf(landing.start);
    final (top, bottom) = (_layout.y(9, row), _layout.y(-1, row));
    final x = _layout.x(landing.start);
    if (landing.kind == .insert) {
      for (var y = top; y < bottom; y += 8) {
        canvas.drawLine(Offset(x - 1.15 * s, y), Offset(x - 1.15 * s, min(y + 4, bottom)), _stroke(color, 2));
      }
      return;
    }
    final perBar = _layout.meter.ticks;
    final length = min(note.value.ticks, perBar - landing.start % perBar);
    canvas.drawRRect(
      RRect.fromLTRBR(x - 1.1 * s, top, x + (length - 1) * _layout.slot + 1.1 * s, bottom, const .circular(5)),
      Paint()..color = color.withValues(alpha: .13),
    );
  }

  void _paintBeam(Canvas canvas, Sprite a, Sprite b, Color color) {
    final s = _layout.space;
    double side(Sprite sprite) => sprite.at.dx + (sprite.tip < 0 ? _stemSide : -_stemSide) * s;
    final thickness = Offset(0, (a.tip < 0 ? .5 : -.5) * s);
    final from = Offset(side(a) - .06 * s, a.at.dy + a.tip);
    final to = Offset(side(b) + .06 * s, b.at.dy + b.tip);
    canvas.drawPath(Path()..addPolygon([from, to, to + thickness, from + thickness], true), Paint()..color = color);
  }

  void _paintTie(Canvas canvas, Sprite a, Sprite b, Color color) {
    final s = _layout.space;
    // On the other side of the head from the stem.
    final side = a.toTip < 0 ? 1 : -1;
    void arc(double x1, double x2, double y1, double y2) {
      final bend = side * (.6 * s + min((x2 - x1).abs() * .06, .7 * s));
      final (from, to) = (y1 + side * .75 * s, y2 + side * .75 * s);
      canvas.drawPath(
        Path()
          ..moveTo(x1, from)
          ..cubicTo(x1 + (x2 - x1) * .25, from + bend, x1 + (x2 - x1) * .75, to + bend, x2, to),
        _stroke(color, 1.8)..strokeCap = .round,
      );
    }

    if ((a.toAt.dy - b.toAt.dy).abs() < 1) return arc(a.at.dx + .3 * s, b.at.dx - .3 * s, a.at.dy, b.at.dy);
    arc(a.at.dx + .3 * s, _layout.width + .6 * s, a.at.dy, a.at.dy);
    arc(_layout.lead - .4 * s, b.at.dx - .3 * s, b.at.dy, b.at.dy);
  }

  @override
  bool shouldRepaint(MusicPainter oldDelegate) => oldDelegate.controller != controller;
}

/// The note in the hand, and one that was just let go off the staff. Drawn over the whole page.
class HeldPainter extends CustomPainter {
  HeldPainter(this.controller, this.staffOffset) : super(repaint: controller.frames);

  final StaffController controller;

  /// Where the staff is in what this paints over.
  final Offset Function() staffOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final drag = controller.drag;
    final gone = controller.gone;
    if (gone == null && !(drag?.hasMoved ?? false)) return;
    final s = controller.layout.space;
    final origin = staffOffset();
    canvas.translate(origin.dx, origin.dy);

    if (gone != null) {
      canvas.save();
      canvas.translate(gone.at.dx, gone.at.dy);
      canvas.scale(1 - .7 * gone.progress);
      paintNote(
        canvas,
        gone.value,
        space: s,
        tip: -3.5 * s,
        color: ink.withValues(alpha: 1 - gone.progress),
      );
      canvas.restore();
    }
    if (drag == null || !drag.hasMoved) return;

    canvas.translate(drag.at.dx, drag.at.dy);
    canvas.scale(1.15);
    final tip = drag.note.step < 4 ? -3.5 * s : 3.5 * s;
    final isOff = drag.landing == null;
    canvas.save();
    canvas.translate(0, 5);
    paintNote(
      canvas,
      drag.note.value,
      space: s,
      tip: tip,
      color: Colors.black.withValues(alpha: isOff ? .15 : .3),
      blur: const .blur(.normal, 3),
    );
    canvas.restore();
    paintNote(canvas, drag.note.value, space: s, tip: tip, color: isOff ? const Color(0xFF8D8D8D) : ink);

    // A ring that closes when the hold is long enough to replace. It waits a moment, so passing by doesn't flash it.
    const wait = .12;
    if (drag.held case final held? when held > wait) {
      final progress = (held - wait) / (StaffController.holdTime - wait);
      canvas.drawArc(
        Rect.fromCircle(center: .zero, radius: 2 * s),
        -pi / 2,
        2 * pi * progress,
        false,
        _stroke(accent, 3),
      );
    }
  }

  @override
  bool shouldRepaint(HeldPainter oldDelegate) => oldDelegate.controller != controller;
}

/// Ticks in words, such as "2½".
String beats(int ticks) => switch ((ticks ~/ 2, ticks.isOdd)) {
  (0, true) => '½',
  (final whole, true) => '$whole½',
  (final whole, false) => '$whole',
};
