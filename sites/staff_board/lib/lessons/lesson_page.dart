import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../sound/sound.dart';
import '../staff/controller.dart';
import '../staff/stage.dart';
import 'lesson.dart';
import 'lessons.dart';

/// Goes through a [Lesson] one part at a time.
class LessonPage extends StatefulWidget {
  const LessonPage(this.lesson, {required this.art, required this.sound, required this.onDone, super.key});

  final Lesson lesson;
  final Art art;
  final Sound sound;
  final VoidCallback onDone;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> with SingleTickerProviderStateMixin {
  late final _controller = StaffController(this, widget.sound, setup: _part.setup);
  late final _stage = Stage(_controller, widget.art);

  var _index = 0;

  /// What the star says about the last answer. Null before there is one.
  ({String text, bool isRight})? _verdict;

  /// Where the note was when it was last checked.
  int? _checkedStep;

  /// The wrong answers so far. They can't be picked again.
  final _wrong = <String>{};

  // Buttons come and go. For people who use keys, the focus moves on to the next one that matters.
  final _page = FocusNode();
  final _controls = FocusNode(canRequestFocus: false, skipTraversal: true);
  final _firstAnswer = FocusNode();
  final _main = FocusNode();

  Lesson get _lesson => widget.lesson;
  bool get _isEnding => _index == _lesson.parts.length;
  Part get _part => _isEnding ? _lesson.ending : _lesson.parts[_index];
  bool get _isAnswered => _verdict?.isRight ?? false;
  bool get _canGoOn => _part is! Question || _isAnswered;

  Lesson? get _nextLesson {
    final next = lessons.indexOf(_lesson) + 1;
    return next < lessons.length ? lessons[next] : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.prefersStill = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final node in [_page, _controls, _firstAnswer, _main]) {
      node.dispose();
    }
    super.dispose();
  }

  void _say(String text) => SemanticsService.sendAnnouncement(View.of(context), text, .ltr);

  void _moveFocus() {
    if (!_controls.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final next = _canGoOn || _part is Place ? _main : _firstAnswer;
      (next.context == null ? _page : next).requestFocus();
    });
  }

  void _goOn() {
    if (!_canGoOn) return;
    if (_isEnding) {
      Navigator.of(context).pushReplacementNamed(_nextLesson?.route ?? '/staff');
      return;
    }
    setState(() {
      _index++;
      _verdict = null;
      _wrong.clear();
    });
    _controller.show(_part.setup);
    _say(_part.text);
    if (_isEnding) {
      widget.onDone();
      // The star takes a lap to celebrate.
      _controller.play();
    }
    _moveFocus();
  }

  void _choose(String choice) {
    final part = _part;
    if (part is! Choose || _isAnswered || _wrong.contains(choice)) return;
    final isRight = choice == part.answer;
    setState(() {
      if (!isRight) _wrong.add(choice);
      _verdict = (text: isRight ? part.praise : part.hint, isRight: isRight);
    });
    if (isRight) _finishQuestion();
    _say(_verdict!.text);
    _moveFocus();
  }

  void _check() {
    final part = _part;
    if (part is! Place || _isAnswered) return;
    final step = _controller.score.note(part.moved)!.step;
    final isRight = part.accepts(step);
    _checkedStep = step;
    setState(() => _verdict = (text: isRight ? part.praise : part.explain(step), isRight: isRight));
    if (isRight) _finishQuestion();
    _say(_verdict!.text);
    _moveFocus();
  }

  void _finishQuestion() {
    _controller
      ..reveal()
      ..play();
  }

  /// On a computer, a letter answers and Enter goes on.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event is! KeyDownEvent || keyboard.isControlPressed || keyboard.isMetaPressed || keyboard.isAltPressed) {
      return .ignored;
    }
    if (_part case Choose(:final choices)) {
      final letter = event.logicalKey.keyLabel.toUpperCase();
      if (choices.contains(letter)) {
        _choose(letter);
        return .handled;
      }
    }
    // Everywhere else, Enter belongs to what has the focus.
    final isEnter = event.logicalKey == .enter || event.logicalKey == .numpadEnter;
    if (!isEnter || !node.hasPrimaryFocus) return .ignored;
    _part is Place && !_isAnswered ? _check() : _goOn();
    return .handled;
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final isLow = screen.height < 480 && screen.width > 1.2 * screen.height;
    final isSmall = isLow || screen.width < 600;
    return Focus(
      focusNode: _page,
      autofocus: true,
      includeSemantics: false,
      onKeyEvent: _onKey,
      child: _stage.page(
        isSmall: isSmall,
        isLow: true,
        builder: (constraints) => Container(
          constraints: BoxConstraints(
            maxWidth: isLow ? 960 : 760,
            minHeight: constraints.maxHeight - MediaQuery.paddingOf(context).vertical,
          ),
          padding: isSmall ? const .fromLTRB(14, 8, 14, 10) : const .fromLTRB(24, 20, 24, 28),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (_, _) => isLow ? _sideways() : _upright(isSmall: isSmall),
          ),
        ),
      ),
    );
  }

  Widget _upright({required bool isSmall}) => Column(
    // Phones keep the buttons near the thumb. Bigger screens keep everything together.
    mainAxisAlignment: isSmall ? .spaceBetween : .start,
    spacing: isSmall ? 10 : 34,
    children: [
      _top(isSmall: isSmall),
      _star(isSmall: isSmall),
      // The star flies above the staff, clear of its own words.
      if (!isSmall) const SizedBox(),
      _staff(),
      _buttons(isSmall: isSmall),
    ],
  );

  Widget _sideways() => Column(
    spacing: 8,
    children: [
      _top(isSmall: true),
      Row(
        spacing: 18,
        children: [
          Expanded(flex: 6, child: _staff()),
          Expanded(
            flex: 5,
            child: Column(spacing: 10, children: [_star(isSmall: true), _buttons(isSmall: true)]),
          ),
        ],
      ),
    ],
  );

  /// The way back, and how far along the lesson is.
  Widget _top({required bool isSmall}) => Row(
    spacing: 14,
    children: [
      const BackArrow(),
      Expanded(
        child: Column(
          crossAxisAlignment: .start,
          spacing: 7,
          children: [
            Semantics(
              headingLevel: 1,
              child: Text(
                _lesson.title,
                style: TextStyle(fontSize: isSmall ? 20 : 28, height: 1, color: soft),
              ),
            ),
            Semantics(
              label: _isEnding ? 'Lesson done' : 'Part ${_index + 1} of ${_lesson.parts.length}',
              child: CustomPaint(
                size: const Size(double.infinity, 8),
                painter: _ProgressPainter(done: _index, count: _lesson.parts.length),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _star({required bool isSmall}) {
    final size = isSmall ? 20.0 : 27.0;
    // Directions for a note that has moved since would be wrong.
    final hasMoved = switch (_part) {
      Place(:final moved) when !_isAnswered => _controller.score.note(moved)?.step != _checkedStep,
      _ => false,
    };
    final verdict = hasMoved ? null : _verdict;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const .only(right: 14),
            child: CustomPaint(
              painter: const BubblePainter(),
              child: Container(
                // Room for a few lines, so the staff stays put when the star says more.
                constraints: BoxConstraints(minHeight: size * 5.1),
                alignment: .center,
                padding: const .fromLTRB(14, 7, 14, 11),
                child: Text(
                  verdict?.text ?? _part.text,
                  textAlign: .center,
                  style: TextStyle(
                    fontSize: size,
                    height: 1.08,
                    color: verdict != null && !verdict.isRight ? const Color(0xFFB3123A) : darkInk,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(key: _stage.star, width: isSmall ? 92 : 160, height: isSmall ? 70 : 128),
      ],
    );
  }

  Widget _staff() => LayoutBuilder(
    builder: (_, constraints) {
      _controller.resize(Size(constraints.maxWidth, double.infinity));
      return Center(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (_, _) => StaffView(
            _stage,
            label: switch (_part) {
              Explore() || Place() when !_isAnswered => 'Staff. Up and down move the note, and Space plays.',
              _ => 'Staff',
            },
          ),
        ),
      );
    },
  );

  Widget _buttons({required bool isSmall}) {
    final part = _part;
    final fontSize = isSmall ? 24.0 : 30.0;
    final height = isSmall ? 50.0 : 60.0;
    final isChecking = part is Place && !_isAnswered;
    final answers = switch (part) {
      Choose(:final choices) => [
        for (final (index, choice) in choices.indexed)
          _wide(
            Semantics(
              selected: _isAnswered && choice == part.answer,
              child: PixelButton(
                choice,
                fontSize: fontSize,
                colors: _isAnswered && choice == part.answer ? pickedBox : quietBox,
                focusNode: index == choices.indexWhere((choice) => !_wrong.contains(choice)) ? _firstAnswer : null,
                onPressed: _wrong.contains(choice) || _isAnswered && choice != part.answer
                    ? null
                    : () => _choose(choice),
              ),
            ),
            height,
          ),
      ],
      // The same as dragging, for people who can't.
      Explore() || Place() when !_isAnswered => [
        for (final (label, steps) in const [('Lower', -1), ('Higher', 1)])
          _wide(
            PixelButton(
              label,
              fontSize: fontSize,
              onPressed: () => _controller.press(() => _controller.changePitch(steps)),
            ),
            height,
          ),
      ],
      _ => const <Widget>[],
    };
    return Focus(
      focusNode: _controls,
      includeSemantics: false,
      child: Column(
        spacing: isSmall ? 10 : 16,
        children: [
          // Takes its room even when empty, so the other buttons stay under the same finger.
          SizedBox(
            height: height,
            child: Row(spacing: isSmall ? 6 : 10, children: answers),
          ),
          Row(
            spacing: isSmall ? 6 : 10,
            children: [
              _wide(
                PixelButton(
                  _controller.isPlaying ? 'Stop' : 'Play',
                  fontSize: fontSize,
                  onPressed: _controller.isPlaying ? _controller.stop : _controller.play,
                ),
                height,
              ),
              _wide(
                PixelButton(
                  isChecking
                      ? 'Check'
                      : !_isEnding
                      ? 'Next'
                      : _nextLesson == null
                      ? 'Free play'
                      : 'Next lesson',
                  fontSize: fontSize,
                  colors: isChecking || _canGoOn ? goldBox : quietBox,
                  focusNode: _main,
                  onPressed: isChecking
                      ? _check
                      : _canGoOn
                      ? _goOn
                      : null,
                ),
                height,
                flex: 2,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _wide(Widget child, double height, {int flex = 1}) => Expanded(
    flex: flex,
    child: SizedBox(height: height, child: child),
  );
}

/// One block for each part of the lesson.
class _ProgressPainter extends CustomPainter {
  const _ProgressPainter({required this.done, required this.count});

  final int done;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2 * pixel;
    final width = (size.width + gap) / count;
    for (var i = 0; i < count; i++) {
      final color = i < done
          ? gold
          : i == done
          ? cream
          : const Color(0xFF33225C);
      canvas.drawRect(Rect.fromLTRB(snap(i * width), 0, snap((i + 1) * width) - gap, size.height), flat(color));
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) => oldDelegate.done != done || oldDelegate.count != count;
}
