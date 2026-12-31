import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../content/words.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../music/score.dart';
import 'controller.dart';

/// Everything on the staff for people who use a keyboard or a screen reader.
///
/// It lies over the staff without showing anything or catching the pointer. Every note is a slider that sets its
/// pitch, because screen readers pass the arrow keys on to those. Only the selected one is a stop for Tab.
class StaffKeys extends StatelessWidget {
  const StaffKeys(this.controller, {super.key});

  final StaffController controller;

  static final _digits = {
    for (final value in NoteValue.values) ...{
      LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + value.index): value,
      LogicalKeyboardKey(LogicalKeyboardKey.numpad1.keyId + value.index): value,
    },
  };

  static final _lessonKeys = <LogicalKeyboardKey>{.arrowUp, .arrowDown, .space};
  static final _addedKeys = <LogicalKeyboardKey>{.arrowLeft, .arrowRight, .delete, .backspace};

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    final keyboard = HardwareKeyboard.instance;
    // Those belong to the browser.
    if (keyboard.isControlPressed || keyboard.isMetaPressed || keyboard.isAltPressed) return .ignored;
    final key = event.logicalKey;
    if (controller.drag != null) {
      if (key == .escape) controller.cancel();
      return key == .tab ? .ignored : .handled;
    }
    final isRepeat = event is KeyRepeatEvent;
    if (!controller.setup.isFree && !_lessonKeys.contains(key)) {
      // Only notes that were added can go anywhere else, or away.
      if (!controller.setup.canAdd || !_addedKeys.contains(key)) return .ignored;
    }
    switch (key) {
      case .arrowLeft || .arrowRight:
        final later = key == .arrowRight;
        keyboard.isShiftPressed ? controller.moveInTime(later: later) : controller.selectNext(later: later);
      case .arrowUp:
        controller.changePitch(1);
      case .arrowDown:
        controller.changePitch(-1);
      case .enter || .numpadEnter:
        if (!isRepeat) controller.add();
      case .delete || .backspace:
        if (!isRepeat) controller.removeSelected();
      case .space:
        if (!isRepeat) controller.isPlaying ? controller.stop() : controller.play();
      case _ when _digits[key] != null:
        if (!isRepeat) controller.changeLength(_digits[key]!);
      default:
        return .ignored;
    }
    return .handled;
  }

  @override
  Widget build(BuildContext context) {
    final layout = controller.layout;
    final s = layout.space;
    final notes = controller.score.notes;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: _onKey,
      onFocusChange: (hasFocus) {
        if (!hasFocus) controller.loseFocus();
      },
      child: Stack(
        fit: .expand,
        children: [
          if (notes.isEmpty && controller.setup.isFree)
            _Stop(
              key: const ValueKey(-1),
              isSelected: true,
              wantsFocus: controller.hasFocus,
              onFocus: () => controller.focusOn(-1),
              semantics: (focus) => Semantics(
                button: true,
                label: 'Empty staff. Add a quarter note',
                focusable: true,
                focused: focus.hasPrimaryFocus,
                onFocus: focus.requestFocus,
                onTap: controller.add,
                hitTestBehavior: .transparent,
                child: const SizedBox.expand(),
              ),
            ),
          // The free staff leaves them out, because there they are only what is left between the notes.
          if (!controller.setup.isFree && !controller.setup.isPlain)
            for (final rest in controller.engraving.rests)
              Positioned.fromRect(
                key: ValueKey('rest ${rest.start} ${rest.clef}'),
                rect: Rect.fromCenter(
                  center: Offset(layout.x(rest.start), layout.y(4, layout.rowOf(rest.start), rest.clef)),
                  width: 3 * s,
                  height: 3 * s,
                ),
                child: Semantics(
                  // How long it is could be the question.
                  label: [
                    controller.setup.count == .secret ? 'Rest' : 'Rest: ${rest.value.kind}',
                    controller.score.timeName(rest.start),
                    if (controller.score.isGrand) rest.clef == .treble ? 'treble staff' : 'bass staff',
                  ].join(', '),
                  child: const SizedBox.expand(),
                ),
              ),
          for (final note in notes)
            Positioned.fromRect(
              key: ValueKey(note.id),
              rect: Rect.fromCenter(
                center: Offset(layout.x(note.start), layout.noteY(note)),
                width: 3 * s,
                height: 3 * s,
              ),
              child: !controller.canMove(note.id)
                  ? _describe(note, null)
                  : _Stop(
                      isSelected: controller.selected == note,
                      wantsFocus: controller.hasFocus && controller.selected == note,
                      onFocus: () => controller.focusOn(note.id),
                      semantics: (focus) => _describe(note, focus),
                    ),
            ),
        ],
      ),
    );
  }

  /// [focus] is null for a note that can't be changed.
  Widget _describe(Note note, FocusNode? focus) {
    final score = controller.score;
    final perBar = score.meter.ticks;
    final isTied = note.start ~/ perBar != (note.end - 1) ~/ perBar;
    final (lowest, highest) = controller.stepsFor(note);
    final isHighest = note.step == highest;
    final isLowest = note.step == lowest;
    final hasName = controller.isNamed(note.id);
    String pitch(int step) {
      final there = score.shift(note, step);
      // Its sign shows, even when its name is a question.
      final sign = hasName ? null : controller.engraving.signs[note.id];
      return [
        if (hasName) spoken(there.letter),
        controller.placeOf(there),
        if (sign != null) 'with a ${sign.name} sign',
      ].join(', ');
    }

    if (!controller.canMove(note.id)) {
      final setup = controller.setup;
      final length = switch (setup.count) {
        .secret => note.look,
        .shown => note.label,
        .off when setup.isPlain => setup.hasSignature ? note.look : null,
        .off => note.label,
      };
      final when = setup.isPlain ? null : score.timeName(note.start);
      final other = score.isTogether
          ? score.notes.where((other) => other.start == note.start && other.id != note.id).firstOrNull
          : null;
      final previous = setup.showsSteps ? score.notes.where((other) => other.end == note.start).firstOrNull : null;
      final distance = previous == null
          ? null
          : 'a ${(note.midi - previous.midi).abs() == 1 ? 'half' : 'whole'} step from the last one';
      final together = other == null ? null : 'together with one on the other staff';
      return Semantics(
        label: 'Note: ${[?length, ?when, pitch(note.step), ?distance, ?together].join(', ')}',
        child: const SizedBox.expand(),
      );
    }

    return Semantics(
      slider: true,
      label: controller.setup.canAdd
          ? '${note.value.label}, ${score.timeName(note.start)}${isTied ? ', tied into the next bar' : ''}'
          : 'The note to move',
      value: pitch(note.step),
      increasedValue: isHighest ? null : pitch(note.step + 1),
      decreasedValue: isLowest ? null : pitch(note.step - 1),
      onIncrease: isHighest ? null : () => controller.slide(note.id, 1),
      onDecrease: isLowest ? null : () => controller.slide(note.id, -1),
      focusable: true,
      focused: focus!.hasPrimaryFocus,
      onFocus: focus.requestFocus,
      hitTestBehavior: .transparent,
      child: const SizedBox.expand(),
    );
  }
}

/// Something on the staff that can have the focus.
class _Stop extends StatefulWidget {
  const _Stop({
    required this.isSelected,
    required this.wantsFocus,
    required this.onFocus,
    required this.semantics,
    super.key,
  });

  final bool isSelected;
  final bool wantsFocus;
  final VoidCallback onFocus;
  final Widget Function(FocusNode focus) semantics;

  @override
  State<_Stop> createState() => _StopState();
}

class _StopState extends State<_Stop> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.wantsFocus) _take();
  }

  @override
  void didUpdateWidget(_Stop old) {
    super.didUpdateWidget(old);
    if (widget.wantsFocus && !old.wantsFocus) _take();
  }

  void _take() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !widget.wantsFocus) return;
    _focus.requestFocus();
    // Only scrolls when the note is out of view.
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  });

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    skipTraversal: !widget.isSelected,
    includeSemantics: false,
    onFocusChange: (hasFocus) {
      if (hasFocus) widget.onFocus();
      setState(() {});
    },
    child: widget.semantics(_focus),
  );
}

/// Buttons for everything a drag does to a note.
class NoteButtons extends StatelessWidget {
  const NoteButtons(this.controller, {required this.fontSize, super.key});

  final StaffController controller;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final words = controller.words;
    Widget button(String text, String label, VoidCallback action) => Expanded(
      child: Semantics(
        label: label,
        button: true,
        enabled: controller.selected != null,
        onTap: controller.selected == null ? null : () => controller.press(action),
        excludeSemantics: true,
        child: PixelButton(
          text,
          fontSize: fontSize,
          onPressed: controller.selected == null ? null : () => controller.press(action),
        ),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Change the selected note',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          spacing: 6,
          children: [
            Row(
              spacing: 6,
              children: [
                button(words('previous'), 'Previous note', () => controller.selectNext(later: false)),
                button(words('next'), 'Next note', () => controller.selectNext(later: true)),
                button(words('remove'), 'Remove note', controller.removeSelected),
              ],
            ),
            Row(
              spacing: 6,
              children: [
                button(words('earlier'), 'Move earlier', () => controller.moveInTime(later: false)),
                button(words('later'), 'Move later', () => controller.moveInTime(later: true)),
                button(words('higher'), 'Move higher', () => controller.changePitch(1)),
                button(words('lower'), 'Move lower', () => controller.changePitch(-1)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What each key does, for as long as someone uses them. Screen readers get this from the staff itself.
class KeyHints extends StatelessWidget {
  const KeyHints(this.words, {required this.fontSize, super.key});

  final Words words;
  final double fontSize;

  List<(String, String)> get _keys => [
    ('Left Right', words('key choose')),
    ('Up Down', words('key pitch')),
    ('Shift + Left Right', words('key move')),
    ('1 to 6', words('key length')),
    ('Enter', words('key add')),
    ('Delete', words('key remove')),
    ('Space', words('key play')),
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      spacing: 18,
      runSpacing: 6,
      children: [
        for (final (key, action) in _keys)
          Row(
            mainAxisSize: .min,
            spacing: 7,
            children: [
              Flexible(
                flex: 3,
                child: CustomPaint(
                  painter: const PixelBox(quietBox),
                  child: Padding(
                    padding: const .fromLTRB(9, 4, 9, 8),
                    child: Text(
                      key,
                      style: TextStyle(fontSize: fontSize, height: 1, color: cream),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  action,
                  style: TextStyle(fontSize: fontSize, height: 1, color: soft),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
