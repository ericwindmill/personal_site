import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../music/piano_key.dart';
import '../music/score.dart';
import '../staff/grab.dart';

export '../music/piano_key.dart';

/// How a key stands out: in the color of a [step], and with its [names], if any. A key that is in a question has a question
/// mark in place of those.
typedef KeyMark = ({int step, List<String> names, bool isAsked});

/// Where the keys are, on whole pixels of the art.
class PianoLayout {
  PianoLayout(double width, {required this.from, required this.to, required this.height})
    : keyWidth = (min(width / (to - from + 1), 52) / pixel).floor() * pixel;

  final int from;
  final int to;
  final double height;

  /// Of a white key.
  final double keyWidth;

  Size get size => Size((to - from + 1) * keyWidth, height);

  Rect white(int step) => Rect.fromLTWH((step - from) * keyWidth, 0, keyWidth, height);

  /// The black key right after a white one.
  Rect black(int step) {
    final width = max(5, (.29 * keyWidth / pixel).round() * 2) * pixel;
    return Rect.fromLTWH(snap((step - from + 1) * keyWidth - width / 2), 0, width, snap(.58 * height));
  }

  Iterable<int> get steps => [for (var step = from; step <= to; step++) step];

  /// The white keys with a black one after them. A black key at the end would be cut off.
  Iterable<int> get blackSteps => steps.where((step) => step < to && hasBlackAfter(step));

  Rect rectOf(PianoKey key) => key.isBlack ? black(key.step) : white(key.step);

  PianoKey? keyAt(Offset point) {
    if (!(Offset.zero & size).contains(point)) return null;
    for (final step in blackSteps) {
      if (black(step).contains(point)) return (step: step, isBlack: true);
    }
    return (step: from + point.dx ~/ keyWidth, isBlack: false);
  }
}

/// Part of a piano. Its keys can be pressed with a pointer, with the arrows and Enter, or with a screen reader.
class Piano extends StatefulWidget {
  const Piano(
    this.layout, {
    required this.named,
    required this.marks,
    required this.sounding,
    required this.frames,
    required this.onPress,
    this.hidesNames = false,
    super.key,
  });

  final PianoLayout layout;

  /// The keys with their names on them. A black key can have two.
  final Map<PianoKey, List<String>> named;

  /// The keys that stand out, at this moment.
  final Map<PianoKey, KeyMark> Function() marks;

  /// The keys that the music is at.
  final Set<PianoKey> Function() sounding;

  /// Ticks when either of those may have changed.
  final Listenable frames;
  final ValueChanged<PianoKey> onPress;

  /// Whether the letter of a key is a question, so that screen readers shouldn't say it.
  final bool hidesNames;

  @override
  State<Piano> createState() => _PianoState();
}

class _PianoState extends State<Piano> {
  /// The key that is held down.
  final _down = ValueNotifier<PianoKey?>(null);

  /// The key that the arrows are at.
  final _at = ValueNotifier<PianoKey?>(null);
  var _isFocused = false;

  @override
  void didUpdateWidget(Piano oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout.from != widget.layout.from || oldWidget.layout.to != widget.layout.to) _at.value = null;
  }

  @override
  void dispose() {
    _down.dispose();
    _at.dispose();
    super.dispose();
  }

  bool _press(Offset global) {
    final box = context.findRenderObject()! as RenderBox;
    final key = widget.layout.keyAt(box.globalToLocal(global));
    if (key == null) return false;
    _down.value = key;
    widget.onPress(key);
    return true;
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    final keys = keysBetween(widget.layout.from, widget.layout.to);
    final at = max(0, keys.indexOf(_at.value ?? keys.first));
    switch (event.logicalKey) {
      case .arrowLeft:
        _at.value = keys[max(0, at - 1)];
      case .arrowRight:
        _at.value = keys[min(keys.length - 1, at + 1)];
      case .enter || .numpadEnter || .space:
        if (event is KeyDownEvent) widget.onPress(keys[at]);
      default:
        return .ignored;
    }
    return .handled;
  }

  /// Where a black key is among the others next to it.
  static String _blackPlaceOf(int step) => switch (pitchName(step)[0]) {
    'C' => 'first of two',
    'D' => 'second of two',
    'F' => 'first of three',
    'G' => 'second of three',
    _ => 'third of three',
  };

  /// Where a white key is among the black ones, which is how people find it.
  static String _placeOf(int step) => switch (pitchName(step)[0]) {
    'C' => 'left of two black keys',
    'D' => 'between two black keys',
    'E' => 'right of two black keys',
    'F' => 'left of three black keys',
    'G' => 'between the first and second of three black keys',
    'A' => 'between the second and third of three black keys',
    _ => 'right of three black keys',
  };

  String _describe(PianoKey key) {
    final mark = widget.marks()[key];
    final names = mark?.names ?? widget.named[key] ?? const [];
    return [
      if (mark != null) 'Marked',
      if (!widget.hidesNames)
        if (key.isBlack) ...names.map(spoken) else pitchName(key.step)[0],
      key.isBlack ? 'black key, ${_blackPlaceOf(key.step)}' : 'white key ${_placeOf(key.step)}',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final Piano(:layout, :onPress) = widget;
    return Focus(
      includeSemantics: false,
      onKeyEvent: _onKey,
      onFocusChange: (hasFocus) => setState(() {
        _isFocused = hasFocus;
        if (hasFocus) _at.value ??= (step: layout.from, isBlack: false);
      }),
      child: Grab(
        onGrab: (event) => _press(event.position),
        onMove: (_) {},
        onDrop: () => _down.value = null,
        onCancel: () => _down.value = null,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: CustomPaint(
            size: layout.size,
            painter: _PianoPainter(this, isFocused: _isFocused),
            child: SizedBox.fromSize(
              size: layout.size,
              child: Stack(
                children: [
                  // The black keys lie on top of the white ones.
                  for (final key in [
                    for (final step in layout.steps) (step: step, isBlack: false),
                    for (final step in layout.blackSteps) (step: step, isBlack: true),
                  ])
                    Positioned.fromRect(
                      rect: layout.rectOf(key),
                      child: Semantics(
                        button: true,
                        label: _describe(key),
                        onTap: () => onPress(key),
                        hitTestBehavior: .transparent,
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PianoPainter extends CustomPainter {
  _PianoPainter(this.state, {required this.isFocused})
    : piano = state.widget,
      super(repaint: Listenable.merge([state.widget.frames, state._down, state._at]));

  final _PianoState state;
  final Piano piano;
  final bool isFocused;

  static const _white = Color(0xFFF1EAFB);
  static const _shade = Color(0xFFB7AFD6);
  static const _black = Color(0xFF3D2B6B);

  /// The color of the note that a key is marked for, unless that would give it away.
  static Color _colorOf(PianoKey key, KeyMark? mark) =>
      mark?.isAsked ?? false ? restColor : pitchColor(mark?.step ?? key.step);

  /// What is written on a key. Two names go below each other.
  String? _textOn(PianoKey key, KeyMark? mark) {
    if (mark?.isAsked ?? false) return '?';
    final names = mark == null || mark.names.isEmpty ? piano.named[key] : mark.names;
    return names?.join('\n');
  }

  @override
  void paint(Canvas canvas, Size size) {
    final layout = piano.layout;
    final marks = piano.marks();
    final sounding = piano.sounding();
    final down = state._down.value;
    canvas.drawRect((Offset.zero & layout.size).inflate(pixel), flat(quietBox.fill));

    for (final step in layout.steps) {
      final PianoKey id = (step: step, isBlack: false);
      final mark = marks[id];
      final isDown = sounding.contains(id) || down == id;
      final color = _colorOf(id, mark);
      // Pale until it is pressed, and then deeper than its note, because the notes are light to stand out in the dark.
      final fill = isDown
          ? _deep(color)
          : mark != null
          ? Color.lerp(_white, color, .4)!
          : _white;
      final key = layout.white(step);
      // A pressed key has gone down, so its front doesn't show.
      final front = isDown ? pixel : 3 * pixel;
      canvas
        ..drawRect(Rect.fromLTRB(key.left, 0, key.right - pixel, key.bottom), flat(Color.lerp(fill, _shade, .75)!))
        ..drawRect(Rect.fromLTRB(key.left, 0, key.right - pixel, key.bottom - front), flat(fill));
      if (isDown) {
        // The keys next to it are higher now, and throw a shadow on it.
        final shadow = flat(Color.lerp(fill, sky, .4)!);
        canvas
          ..drawRect(Rect.fromLTRB(key.left, 0, key.left + pixel, key.bottom), shadow)
          ..drawRect(Rect.fromLTRB(key.right - 2 * pixel, 0, key.right - pixel, key.bottom), shadow);
      }
      if (_textOn(id, mark) case final text?) {
        final ink = fill.computeLuminance() < .22 ? cream : darkInk;
        _paintText(canvas, text, key, isDown: isDown, color: ink);
      }
    }

    for (final step in layout.blackSteps) {
      final key = layout.black(step);
      final PianoKey id = (step: step, isBlack: true);
      final mark = marks[id];
      final isDown = sounding.contains(id) || down == id;
      final color = _colorOf(id, mark);
      // The other way around from the white keys: these are dark, and light up when they are pressed.
      final fill = isDown
          ? color
          : mark != null
          ? Color.lerp(_black, color, .42)!
          : _black;
      canvas
        ..drawRect(Rect.fromLTRB(key.left - pixel, 0, key.right + pixel, key.bottom + pixel), flat(sky))
        ..drawRect(key, flat(const Color(0xFF241640)))
        ..drawRect(
          Rect.fromLTRB(key.left + pixel, 0, key.right - pixel, key.bottom - (isDown ? 1 : 3) * pixel),
          flat(fill),
        );
      if (_textOn(id, mark) case final text?) {
        _paintText(canvas, text, key, isDown: isDown, color: isDown ? darkInk : cream);
      }
    }

    if (isFocused && state._at.value != null) {
      final at = state._at.value!;
      final key = layout.rectOf(at);
      final box = Rect.fromLTRB(key.left, key.bottom - 2 * pixel, key.right - (at.isBlack ? 0 : pixel), key.bottom);
      canvas.drawRect(box, flat(sky));
      canvas.drawRect(Rect.fromLTRB(box.left, box.top + 2 * pixel, box.right, box.bottom + 3 * pixel), flat(gold));
    }
  }

  static Color _deep(Color color) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withSaturation(min(1, hsl.saturation * 1.1)).withLightness(hsl.lightness * .74).toColor();
  }

  void _paintText(Canvas canvas, String text, Rect key, {required bool isDown, required Color color}) {
    // Two characters are about as wide as they are high.
    final isLong = text.split('\n').any((line) => line.length > 1);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Jersey 15',
          fontSize: min(text.contains('\n') ? 20 : 26, key.width * (isLong ? .8 : 1)),
          height: .85,
          color: color,
        ),
      ),
      textAlign: .center,
      textDirection: .ltr,
    )..layout();
    painter
      ..paint(
        canvas,
        Offset(key.center.dx - pixel / 2 - painter.width / 2, key.bottom - painter.height - (isDown ? 4 : 8)),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(_PianoPainter oldDelegate) => true;
}
