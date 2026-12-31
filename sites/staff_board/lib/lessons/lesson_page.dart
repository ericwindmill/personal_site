import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../content/words.dart';
import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../look/copyable.dart';
import '../look/move_buttons.dart';
import '../music/score.dart';
import '../piano/piano.dart';
import '../sound/sound.dart';
import '../staff/controller.dart';
import '../staff/palette.dart';
import '../staff/stage.dart';
import '../tutorial/tutorial.dart';
import '../tutorial/vignette.dart';
import 'lesson.dart';

/// Goes through a [Lesson] one part at a time.
class LessonPage extends StatefulWidget {
  const LessonPage(
    this.lesson, {
    required this.content,
    required this.art,
    required this.sound,
    required this.tutorial,
    required this.onDone,
    super.key,
  });

  final Lesson lesson;
  final Content content;
  final Art art;
  final Sound sound;
  final Tutorial tutorial;
  final VoidCallback onDone;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> with SingleTickerProviderStateMixin {
  late final _controller = StaffController(this, widget.sound, widget.content.freePlay, setup: _part.setup)
    ..announce = _announce;
  late final _stage = Stage(_controller, widget.art);

  var _index = 0;

  /// What the star says about the last answer. Null before there is one.
  ({String text, bool isRight})? _verdict;

  /// The notes of every question that was answered, as they were then. Going back to one shows its answer.
  final _answered = <int, Score>{};

  /// The staff when it was last checked.
  Score? _checked;

  /// The notes of a [Press] whose key was found, by their id.
  final _found = <int>{};

  /// Waits for the last key to finish sounding before the music starts.
  Timer? _encore;

  /// The wrong answers so far. They can't be picked again.
  final _wrong = <String>{};

  // Buttons come and go. For people who use keys, the focus moves on to the next one that matters.
  final _page = FocusNode();
  final _controls = FocusNode(canRequestFocus: false, skipTraversal: true);
  final _firstAnswer = FocusNode();
  final _main = FocusNode();

  // Text that can be copied takes the focus when it is clicked, but Tab goes past it.
  final _titleText = FocusNode(skipTraversal: true);
  final _starText = FocusNode(skipTraversal: true);

  Lesson get _lesson => widget.lesson;
  bool get _isEnding => _index == _lesson.parts.length;
  Part get _part => _isEnding ? _lesson.ending : _lesson.parts[_index];
  bool get _isAnswered => _answered.containsKey(_index);
  Words get _words => widget.content.learn;
  bool get _isChecking => _part is Task && !_isAnswered;
  bool get _canGoOn => _part is! Question || _isAnswered;

  /// The lesson that is this many places after this one, if there is one.
  Lesson? _lessonAt(int places) {
    final lessons = widget.content.lessons;
    final index = lessons.indexOf(_lesson) + places;
    return index < 0 ? null : lessons.elementAtOrNull(index);
  }

  @override
  void initState() {
    super.initState();
    _askForKey();
    _explain();
  }

  /// Shows how to do something on the staff, the first time there is something to do.
  void _explain() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final vignettes = switch (_part) {
      Explore() || Place() => const [Vignette.pitch],
      Swap() => const [Vignette.swap, Vignette.takeOff],
      Tell() || Choose() || Press() => const <Vignette>[],
    };
    widget.tutorial.show(context, vignettes, hasButtons: true);
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.prefersStill = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _encore?.cancel();
    _controller.dispose();
    for (final node in [_page, _controls, _firstAnswer, _main, _titleText, _starText]) {
      node.dispose();
    }
    super.dispose();
  }

  void _say(String text) {
    // What was selected in the words before would stay selected in these.
    if (_starText.hasFocus) _page.requestFocus();
    SemanticsService.sendAnnouncement(View.of(context), spoken(text), .ltr);
  }

  /// Says what a box or a key did. Notes that only go up and down are sliders, which speak for themselves.
  void _announce(String text) {
    if (_part is Swap) _say(text);
  }

  void _moveFocus() {
    if (!_controls.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final next = _canGoOn || _isChecking ? _main : _firstAnswer;
      (next.context == null ? _page : next).requestFocus();
    });
  }

  void _goOn() {
    if (!_canGoOn) return;
    if (_isEnding) {
      final next = _lessonAt(1);
      next == null ? Navigator.of(context).pop() : _openLesson(next);
      return;
    }
    _show(_index + 1);
    _moveFocus();
    if (_isEnding) {
      widget.onDone();
      // The star takes a lap to celebrate.
      _controller.play();
    }
  }

  /// Goes back one part, or from the first part to the lesson before this one.
  void _goBack() {
    final previous = _lessonAt(-1);
    if (_index > 0) {
      _show(_index - 1);
      // The focus stays with this button, for as long as there is somewhere to go back to.
      if (_index == 0 && previous == null) _moveFocus();
    } else if (previous != null) {
      _openLesson(previous);
    }
  }

  void _openLesson(Lesson lesson) => Navigator.of(context).pushReplacementNamed(lesson.route);

  void _show(int index) {
    _encore?.cancel();
    setState(() {
      _index = index;
      _wrong.clear();
      _found.clear();
      _verdict = switch (_part) {
        Question(:final praise) when _isAnswered => (text: praise, isRight: true),
        _ => null,
      };
    });
    final setup = _part.setup;
    final answered = _answered[index];
    _controller.show(answered == null ? setup : setup.revealed(answered));
    _askForKey();
    _say(_verdict?.text ?? _part.text);
    _explain();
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

  /// Marks the notes to press a key for, when there are others.
  void _askForKey() {
    if (_part case final Press part when part.notes.length > 1 && !_isAnswered) _controller.asked = part.next(_found);
  }

  /// Puts the note of an [Explore] on a key. Black keys count once there is a sharp or a flat, and that says which of their
  /// two names to use.
  void _moveToKey(PianoKey key) {
    if (key.isBlack && !_part.music.hasAltered) return;
    final isFlat = _part.music.score.key.fifths < 0 || _part.music.score.notes.first.alter < 0;
    final Pitch pitch = !key.isBlack
        ? (step: key.step, alter: 0)
        : isFlat
        ? (step: key.step + 1, alter: -1)
        : (step: key.step, alter: 1);
    final (:step, :alter) = pitch;
    final note = _controller.score.notes.first;
    final (lowest, highest) = _controller.stepsFor(note);
    if (step < lowest || step > highest) return;
    _controller.press(() => _controller.changePitch(step - note.step, alter: alter));
  }

  void _pressKey(PianoKey key) {
    _encore?.cancel();
    _controller
      ..stop()
      ..sound.playNote(keyPitch(key));
    final part = _part;
    if (part is Explore) {
      _moveToKey(key);
      return;
    }
    if (part is! Press || _isAnswered) return;
    final id = part.match(key, _found);
    if (id == null) {
      final problem = part.problem(key, _found, _words);
      setState(() => _verdict = (text: problem, isRight: false));
      _say(problem);
      return;
    }
    final isLast = _found.length == part.notes.length - 1;
    final text = isLast
        ? part.praise
        : part.music.namesKeys
        ? _words('right key', {
            'letter': part.music.score.note(id)!.letter,
            'number': _found.length + 2,
            'count': part.notes.length,
          })
        : _words('right key without a name', {'number': _found.length + 2, 'count': part.notes.length});
    setState(() {
      _found.add(id);
      _verdict = (text: text, isRight: true);
    });
    if (isLast) {
      _finishQuestion();
      _moveFocus();
    } else {
      _controller.name(id, next: part.next(_found));
    }
    _say(text);
  }

  void _check() {
    final part = _part;
    if (part is! Task || _isAnswered) return;
    final score = _checked = _controller.score;
    final problem = part.problem(score, _words);
    setState(() => _verdict = (text: problem ?? part.praise, isRight: problem == null));
    if (problem == null) _finishQuestion();
    _say(_verdict!.text);
    _moveFocus();
  }

  void _finishQuestion() {
    setState(() => _answered[_index] = _controller.score);
    _controller.reveal();
    if (_part is Press) {
      _encore = Timer(Sound.noteLength + const Duration(milliseconds: 100), _controller.play);
    } else {
      _controller.play();
    }
  }

  /// On a computer, a letter or a number answers and Enter goes on.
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
    if (_part case final Press part when !_isAnswered) {
      final letter = event.logicalKey.keyLabel.toUpperCase();
      final piano = part.music.piano!;
      // Several keys can have the same letter. The ones that are asked for go first.
      final steps = [
        for (final id in part.next(_found))
          if (part.music.score.note(id)!.alter == 0) part.notes[id],
        for (var step = piano.from; step <= piano.to; step++) step,
      ];
      final step = steps.where((step) => pitchName(step)[0] == letter).firstOrNull;
      if (step != null) {
        _pressKey((step: step, isBlack: false));
        return .handled;
      }
    }
    // Everywhere else, Enter belongs to what has the focus.
    final isEnter = event.logicalKey == .enter || event.logicalKey == .numpadEnter;
    if (!isEnter || ![node, _titleText, _starText].any((node) => node.hasPrimaryFocus)) return .ignored;
    _isChecking ? _check() : _goOn();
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

  Widget _upright({required bool isSmall}) {
    // A piano takes a lot of room next to two staves, or to a staff and answers, so everything else makes some.
    final Music(:score, :hasStaff, :piano) = _part.music;
    final isFull = piano != null && (score.isGrand || hasStaff && _part is Choose);
    return Column(
      // Phones keep the buttons near the thumb. Bigger screens keep everything together.
      mainAxisAlignment: isSmall ? .spaceBetween : .start,
      spacing: isSmall
          ? 10
          : isFull
          ? 20
          : 34,
      children: [
        _top(isSmall: isSmall),
        _star(isSmall: isSmall),
        // The star flies above the staff, clear of its own words.
        if (!isSmall) const SizedBox(),
        _music(
          pianoHeight: isSmall
              ? 92
              : isFull
              ? 104
              : 140,
        ),
        _buttons(isSmall: isSmall),
      ],
    );
  }

  Widget _sideways() => Column(
    spacing: 8,
    children: [
      _top(isSmall: true),
      Row(
        spacing: 18,
        children: [
          Expanded(flex: 6, child: _music(pianoHeight: 72)),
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
      BackArrow(widget.content.app('back')),
      Expanded(
        child: Column(
          crossAxisAlignment: .start,
          spacing: 7,
          children: [
            Semantics(
              headingLevel: 1,
              child: Copyable(
                focusNode: _titleText,
                child: Text(
                  _lesson.title,
                  selectionColor: const Color(0xFF5A3FA0),
                  style: TextStyle(fontSize: isSmall ? 20 : 28, height: 1, color: soft),
                ),
              ),
            ),
            Semantics(
              label: _isEnding
                  ? _words('lesson done')
                  : _words('part', {'number': _index + 1, 'count': _lesson.parts.length}),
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
    // Directions for a staff that has changed since would be wrong.
    final hasChanged = _isChecking && !identical(_controller.score, _checked);
    final trouble = _part is Swap ? _controller.trouble : null;
    final verdict = trouble != null
        ? (text: trouble, isRight: false)
        : hasChanged
        ? null
        : _verdict;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const .only(right: 14),
            child: CustomPaint(
              painter: const BubblePainter(),
              // Around all of the bubble, so that a drag can start next to the words.
              child: Copyable(
                focusNode: _starText,
                child: Container(
                  // Room for a few lines, so the staff stays put when the star says more.
                  constraints: BoxConstraints(minHeight: size * 5.1),
                  alignment: .center,
                  padding: const .fromLTRB(14, 7, 14, 11),
                  child: Text(
                    verdict?.text ?? _part.text,
                    semanticsLabel: spoken(verdict?.text ?? _part.text),
                    textAlign: .center,
                    selectionColor: const Color(0xFFCDB5FF),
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
        ),
        SizedBox(key: _stage.star, width: isSmall ? 92 : 160, height: isSmall ? 70 : 128),
      ],
    );
  }

  /// The staff, the piano, or both.
  Widget _music({required double pianoHeight}) {
    final Music(:hasStaff, :piano) = _part.music;
    if (piano == null) return _staff();
    return Column(
      spacing: 8,
      children: [
        if (hasStaff) _staff(),
        LayoutBuilder(
          builder: (_, constraints) {
            final layout = PianoLayout(constraints.maxWidth, from: piano.from, to: piano.to, height: pianoHeight);
            final keys = Piano(
              layout,
              named: _namesOf(piano.named),
              marks: _marks,
              sounding: _sounding,
              frames: _controller.frames,
              hidesNames: switch (_part) {
                Choose(:final asked) => asked.isNotEmpty && !_isAnswered,
                Place() => !_isAnswered,
                _ => false,
              },
              onPress: _pressKey,
            );
            if (hasStaff) return Center(child: keys);
            // The star flies over the keys.
            _controller
              ..resize(Size(constraints.maxWidth, double.infinity))
              ..overKey = (note) => layout.rectOf(keyOf(note.pitch)).topCenter;
            return Center(
              child: _stage.insteadOfStaff(size: layout.size, child: keys),
            );
          },
        ),
      ],
    );
  }

  /// The piano keys that stand out: those of the notes, as long as they aren't the answer.
  Map<PianoKey, KeyMark> _marks() {
    final score = _part.music.score;
    return switch (_part) {
      Press() when !_isAnswered => _mark([for (final id in _found) score.note(id)!]),
      // The note has to go to this key.
      Place(:final moved, :final exactly?) => _mark([score.shift(score.note(moved)!, exactly)], isAsked: !_isAnswered),
      _ => _mark(_controller.shown.notes),
    };
  }

  Map<PianoKey, KeyMark> _mark(Iterable<Note> notes, {bool isAsked = false}) {
    final names = _namesOf({
      if (_part.music.namesKeys)
        for (final note in notes) note.pitch,
    });
    return {
      for (final note in notes)
        keyOf(note.pitch): (
          step: note.step,
          names: names[keyOf(note.pitch)] ?? const [],
          isAsked: isAsked || !_controller.isNamed(note.id) && _part is! Place,
        ),
    };
  }

  /// What to write on the piano's keys. Two pitches can share one.
  static Map<PianoKey, List<String>> _namesOf(Set<Pitch> pitches) {
    final names = <PianoKey, List<String>>{};
    for (final (:step, :alter) in pitches) {
      final onKey = names[keyOf((step: step, alter: alter))] ??= [];
      final name = letterOf(step, alter);
      if (!onKey.contains(name)) onKey.add(name);
    }
    return names;
  }

  /// The keys of the notes that the music is at. They come up for a moment before the next ones. As long as finding a key or
  /// its place is the question, Play doesn't give that away.
  Set<PianoKey> _sounding() {
    if (_part is Press || _part is Place) {
      if (!_isAnswered) return const {};
    }
    final playhead = _controller.playhead;
    if (playhead == null) return const {};
    return {
      for (final note in _controller.score.notes)
        if (note.start <= playhead && playhead < note.end - .25) keyOf(note.pitch),
    };
  }

  Widget _staff() {
    final names = _part.music.names.toList()..sort();
    final canMove = _isMovable && !_isAnswered;
    final label = [
      canMove ? _words('staff to move on') : _words('staff'),
      if (_controller.score.isGrand)
        _words('staff both')
      else if (_controller.score.clefs.single == .bass)
        _words('staff bass'),
      if (_controller.setup.hasSignature && !_controller.setup.hidesMeter)
        _words('staff meter', {'meter': _controller.score.meter.label}),
      if (!_controller.score.key.isEmpty)
        _words('staff key', {
          'names': _controller.score.key.letters
              .map((letter) => spoken('$letter${_controller.score.key.sign.suffix}'))
              .join(', '),
        }),
      if (names.isNotEmpty) _words('staff names', {'names': names.map((step) => pitchName(step)[0]).join(', ')}),
    ].join(' ');
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (_, constraints) {
              _controller.resize(Size(constraints.maxWidth, double.infinity));
              return Center(
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (_, _) => StaffView(_stage, label: label),
                ),
              );
            },
          ),
        ),
        // They stay once the answer is right, so that nothing jumps.
        if (_isMovable)
          MoveButtons(
            _words,
            onMove: canMove ? (steps) => _controller.press(() => _controller.changePitch(steps)) : null,
          ),
      ],
    );
  }

  /// Whether this part is about how high a note is, or was until it was answered.
  bool get _isMovable => switch (_part) {
    Explore() || Place() => true,
    Swap(:final letter) => letter != null,
    Tell() || Choose() || Press() => false,
  };

  /// The notes to swap rests for, and a button to try again. They dim once the answer is right.
  Widget _boxes(Swap part, {required bool isSmall}) {
    final hasAdded = _controller.score.notes.length > part.notes.length;
    return ExcludeFocus(
      excluding: !_isChecking,
      child: ExcludeSemantics(
        excluding: !_isChecking,
        child: Opacity(
          opacity: _isChecking ? 1 : .4,
          child: Row(
            spacing: isSmall ? 6 : 10,
            children: [
              Expanded(flex: 3, child: Palette(_stage, part.values, isSmall: true)),
              _wide(
                PixelButton(
                  _words('start over'),
                  fontSize: isSmall ? 22 : 26,
                  canWrap: true,
                  onPressed: _isChecking && hasAdded ? _controller.startOver : null,
                ),
                isSmall ? 50 : 60,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttons({required bool isSmall}) {
    final part = _part;
    final fontSize = isSmall ? 24.0 : 30.0;
    final height = isSmall ? 50.0 : 60.0;
    final gap = isSmall ? 6.0 : 10.0;
    final answers = switch (part) {
      Choose(:final choices) => [
        for (final (index, choice) in choices.indexed)
          _wide(
            Semantics(
              selected: _isAnswered && choice == part.answer,
              child: PixelButton(
                choice,
                fontSize: fontSize,
                canWrap: true,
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
      _ => const <Widget>[],
    };
    final isFirst = _index == 0;
    return Focus(
      focusNode: _controls,
      includeSemantics: false,
      child: Column(
        spacing: isSmall ? 14 : 24,
        children: [
          // Takes its room even when empty, so the other buttons stay under the same finger.
          if (part is Swap)
            _boxes(part, isSmall: isSmall)
          else if (part.music.piano == null || part is Choose)
            SizedBox(
              height: height,
              child: Row(spacing: gap, children: answers),
            ),
          // Keeps the answers apart from the buttons that are always there.
          const CustomPaint(size: Size(double.infinity, pixel), painter: _DotsPainter()),
          Row(
            spacing: gap,
            children: [
              _wide(
                PixelButton(
                  isFirst ? _words('previous lesson') : _words('back'),
                  fontSize: fontSize,
                  canWrap: true,
                  onPressed: isFirst && _lessonAt(-1) == null ? null : _goBack,
                ),
                height,
                flex: 3,
              ),
              _wide(
                PixelButton(
                  _controller.isPlaying ? _words('stop') : _words('play'),
                  fontSize: fontSize,
                  onPressed: () {
                    _encore?.cancel();
                    _controller.isPlaying ? _controller.stop() : _controller.play();
                  },
                ),
                height,
                flex: 3,
              ),
              _wide(
                PixelButton(
                  _isChecking
                      ? _words('check')
                      : !_isEnding
                      ? _words('next')
                      : _lessonAt(1) == null
                      ? _words('all lessons')
                      : _words('next lesson'),
                  fontSize: fontSize,
                  canWrap: true,
                  colors: _isChecking || _canGoOn ? goldBox : quietBox,
                  focusNode: _main,
                  onPressed: _isChecking
                      ? _check
                      : _canGoOn
                      ? _goOn
                      : null,
                ),
                height,
                flex: 4,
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

/// A dotted line.
class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    for (var x = 0.0; x < size.width; x += 4 * pixel) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 2 * pixel, pixel), flat(const Color(0xFF6F5BAA)));
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => false;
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
