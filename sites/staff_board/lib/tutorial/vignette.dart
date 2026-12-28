import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../look/move_buttons.dart';
import '../music/score.dart';
import '../sound/sound.dart';
import '../staff/controller.dart';
import '../staff/painters.dart';

/// Something about the staff that an animation can show. The names are kept on people's devices, so changing one shows
/// its animation again.
enum Vignette {
  pitch,
  add,
  move,

  /// Adding the note that a bar is missing, and removing one. For lessons.
  fill,
  takeOff,
}

/// One stretch of an animation: the hand goes [to] a place, or waits, and [then] something happens.
typedef _Step = ({double seconds, Offset Function()? to, VoidCallback? then});

/// A small staff where a hand shows how something works, over and over. It is the real staff without its sound, so it
/// always does what the staff does.
class VignetteView extends StatefulWidget {
  const VignetteView(this.vignette, {required this.content, required this.art, this.hasButtons = false, super.key});

  final Vignette vignette;
  final Content content;
  final Art art;

  /// Whether to change the pitch on a plain staff with Higher and Lower, like in the lessons.
  final bool hasButtons;

  @override
  State<VignetteView> createState() => _VignetteViewState();
}

class _VignetteViewState extends State<VignetteView> with TickerProviderStateMixin {
  late final _controller = StaffController(
    this,
    const Silence(),
    widget.content.freePlay,
    setup: switch (widget.vignette) {
      .pitch when widget.hasButtons => .lesson(_score(const [3], start: 2), movable: const {0}),
      .pitch => .free(_score(const [2, 4, 1])),
      .add => .free(_score(const [2, 4])),
      .move => .free(_score(const [6, 1, 2, 3])),
      .fill => .lesson(_score(const [2, 4, 1]), hasBars: true, canAdd: true, count: .shown),
      .takeOff => .lesson(
        _score(const [2, 4, 1, 5]),
        hasBars: true,
        canAdd: true,
        movable: const {3},
        count: .shown,
      ),
    },
  )..hasCounts = false;

  bool get _hasButtons => widget.hasButtons && widget.vignette == .pitch;
  late final Ticker _ticker = createTicker(_tick);

  final _stack = GlobalKey();
  final _staff = GlobalKey();
  final _box = GlobalKey();
  final _higher = GlobalKey();

  /// Where the hand is, and whether it presses.
  final _hand = ValueNotifier<({Offset at, bool isDown})?>(null);
  final _pressed = ValueNotifier<int?>(null);

  late final List<_Step> _steps = _script();
  var _index = 0;
  double _time = 0;
  Offset? _from;
  Duration _last = .zero;

  static Score _score(List<int> steps, {int start = 0}) => Score(
    meter: .fourFour,
    bars: 1,
    notes: [for (final (id, step) in steps.indexed) Note(id: id, start: start + 2 * id, value: .quarter, step: step)],
  );

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.prefersStill = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    _hand.dispose();
    _pressed.dispose();
    super.dispose();
  }

  RenderBox _render(GlobalKey key) => key.currentContext!.findRenderObject()! as RenderBox;

  Offset _staffOffset() => _render(_staff).localToGlobal(.zero, ancestor: _render(_stack));

  /// A place on the staff, by its time and pitch.
  Offset Function() _spot(double tick, int step) => () {
    final layout = _controller.layout;
    return _staffOffset() + Offset(layout.x(0) + tick * layout.slot, layout.y(step, 0));
  };

  List<_Step> _script() {
    _Step go(double seconds, Offset Function() to, [VoidCallback? then]) => (seconds: seconds, to: to, then: then);
    _Step wait(double seconds, [VoidCallback? then]) => (seconds: seconds, to: null, then: then);

    void hold(bool isDown) => _hand.value = (at: _hand.value!.at, isDown: isDown);
    void pickUp() {
      hold(true);
      _controller.pickUp(_hand.value!.at - _staffOffset());
    }

    void drop() {
      hold(false);
      _controller.drop();
    }

    Offset button(int steps) {
      final box = _render(_higher);
      return box.localToGlobal(
        Offset(box.size.width * .5, box.size.height * (steps > 0 ? .3 : .85)),
        ancestor: _render(_stack),
      );
    }

    List<_Step> press(int steps, int times) => [
      go(.7, () => button(steps)),
      for (var i = 0; i < times; i++) ...[
        wait(.25, () {
          hold(true);
          _pressed.value = steps;
          _controller.press(() => _controller.changePitch(steps));
        }),
        wait(.2, () {
          hold(false);
          _pressed.value = null;
        }),
      ],
    ];

    Offset box() {
      final box = _render(_box);
      return box.localToGlobal(box.size.center(const Offset(0, -4)), ancestor: _render(_stack));
    }

    void pickNew() {
      hold(true);
      _controller.pickNew(.quarter, _hand.value!.at - _staffOffset(), isTouch: false);
    }

    final again = wait(1.2, _controller.startOver);
    switch (widget.vignette) {
      case .pitch:
        final (tick, step) = _hasButtons ? (2.0, 3) : (2.0, 4);
        return [
          go(.7, _spot(tick, step)),
          wait(.25, pickUp),
          go(.9, _spot(tick, 7)),
          wait(.4),
          go(1.2, _spot(tick, 1)),
          wait(.4),
          go(.6, _spot(tick, 3), drop),
          if (_hasButtons) ...[...press(1, 3), ...press(-1, 3)],
          again,
        ];
      case .add:
        return [
          go(.7, box),
          wait(.3, pickNew),
          go(1.3, _spot(4, 6)),
          wait(.5, drop),
          again,
        ];
      case .move:
        return [
          go(.7, _spot(0, 6)),
          wait(.25, pickUp),
          go(1.2, _spot(5, 6)),
          wait(.7),
          go(.8, _spot(3, 6)),
          wait(.7, drop),
          again,
        ];
      case .fill:
        return [
          // First by dragging, and then with a tap.
          go(.7, box),
          wait(.3, pickNew),
          // Around the other notes, so they stay where they are.
          go(.6, () => Offset(_spot(6, 3)().dx, box().dy)),
          go(.8, _spot(6, 3)),
          wait(.5, drop),
          again,
          go(.9, box),
          wait(.4, pickNew),
          wait(.2, drop),
          again,
        ];
      case .takeOff:
        return [
          go(.7, _spot(6, 5)),
          wait(.3, pickUp),
          go(1.1, box),
          wait(.5, drop),
          again,
        ];
    }
  }

  void _tick(Duration elapsed) {
    // Nothing has its place before the first frame.
    if (_staff.currentContext == null) return;
    _time += (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    final (:seconds, :to, :then) = _steps[_index];
    final isOver = _time >= seconds;
    if (to != null) {
      final from = _from ??= _hand.value?.at ?? _render(_stack).size.bottomRight(const Offset(-40, -30));
      // For people who ask for less motion, the hand is just in the next place.
      final part = isOver
          ? 1.0
          : _controller.prefersStill
          ? 0.0
          : Curves.easeInOut.transform(max(0, _time / seconds));
      final at = Offset.lerp(from, to(), part)!;
      _hand.value = (at: at, isDown: _hand.value?.isDown ?? false);
      if (_controller.drag != null) _controller.moveTo(at - _staffOffset());
    }
    if (!isOver) return;
    then?.call();
    _index = (_index + 1) % _steps.length;
    _time = 0;
    _from = null;
  }

  @override
  Widget build(BuildContext context) {
    final VignetteView(:art, :vignette, :content) = widget;
    Widget over(CustomPainter painter) => Positioned.fill(child: CustomPaint(painter: painter));
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          key: _stack,
          children: [
            over(TailPainter(_controller, art, _staffOffset)),
            Column(
              mainAxisSize: .min,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    Expanded(child: _drawStaff()),
                    if (_hasButtons)
                      ExcludeFocus(
                        child: ValueListenableBuilder(
                          key: _higher,
                          valueListenable: _pressed,
                          builder: (_, pressed, _) => MoveButtons(content.learn, pressed: pressed, onMove: (_) {}),
                        ),
                      ),
                  ],
                ),
                if (vignette == .add || vignette == .fill || vignette == .takeOff)
                  CustomPaint(
                    key: _box,
                    painter: const PixelBox(noteBox),
                    child: SizedBox(
                      width: 62,
                      height: 64,
                      child: Align(
                        alignment: const Alignment(0, -.4),
                        child: CustomPaint(size: const Size(30, 42), painter: NoteIconPainter(.quarter, art, 10)),
                      ),
                    ),
                  ),
              ],
            ),
            over(AbovePainter(_controller, art, _staffOffset, isSmall: true, isLow: false)),
            over(_HandPainter(_hand)),
          ],
        ),
      ),
    );
  }

  Widget _drawStaff() => LayoutBuilder(
    builder: (_, constraints) {
      _controller.resize(Size(constraints.maxWidth, 140));
      return Center(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (_, _) => SizedBox(
            key: _staff,
            width: _controller.layout.width,
            height: _controller.layout.height,
            child: Stack(
              fit: .expand,
              clipBehavior: .none,
              children: [
                CustomPaint(painter: EmptyStaffPainter(_controller.layout, widget.art)),
                CustomPaint(painter: MusicPainter(_controller, widget.art)),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// A hand that points at things. Lines come out of its finger while it presses.
class _HandPainter extends CustomPainter {
  _HandPainter(this.hand) : super(repaint: hand);

  final ValueNotifier<({Offset at, bool isDown})?> hand;

  static const _rows = [
    '....##.......',
    '...#oo#......',
    '...#oo#......',
    '...#oo#......',
    '...#oo###....',
    '...#oo#oo###.',
    '.###oo#oo#oo#',
    '#oo#oooooooo#',
    '#ooooooooooo#',
    '.#oooooooooo#',
    '..#ooooooooo#',
    '..#oooooooo#.',
    '...#ooooooo#.',
    '...#########.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (hand.value case (:final at, :final isDown)) {
      canvas.translate(snap(at.dx), snap(at.dy));
      if (isDown) {
        for (final (x, y) in const [(-6, -1), (-5, -5), (5, -5), (6, -1)]) {
          canvas.drawRect(Rect.fromLTWH(x * pixel - pixel, y * pixel, 2 * pixel, 2 * pixel), flat(gold));
        }
      }
      // The tip of the finger is just below the place it points at, so the note stays in sight.
      canvas.translate(-5 * pixel, isDown ? pixel : 3 * pixel);
      for (final (y, row) in _rows.indexed) {
        for (var x = 0; x < row.length; x++) {
          if (row[x] == '.') continue;
          canvas.drawRect(
            Rect.fromLTWH(x * pixel, y * pixel, pixel, pixel),
            flat(row[x] == '#' ? darkInk : bubbleBox.fill),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HandPainter oldDelegate) => oldDelegate.hand != hand;
}
