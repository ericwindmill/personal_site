import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../content/words.dart';
import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../music/score.dart';
import '../sound/sound.dart';
import '../tutorial/tutorial.dart';
import 'controller.dart';
import 'keys.dart';
import 'palette.dart';
import 'stage.dart';

/// How the page is arranged.
enum _Shape { phone, sideways, tablet, computer }

/// A staff to play with: drag notes on, off and around.
class Sandbox extends StatefulWidget {
  const Sandbox({required this.content, required this.art, required this.sound, required this.tutorial, super.key});

  final Content content;
  final Art art;
  final Sound sound;
  final Tutorial tutorial;

  @override
  State<Sandbox> createState() => _SandboxState();
}

class _SandboxState extends State<Sandbox> with SingleTickerProviderStateMixin {
  Words get _words => widget.content.freePlay;

  late final _controller = StaffController(this, widget.sound, _words)..announce = _announce;
  late final _stage = Stage(_controller, widget.art);
  final _buttonsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.tutorial.show(context, const [.pitch, .add, .move]);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.prefersStill = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _announce(String text) => SemanticsService.sendAnnouncement(View.of(context), text, .ltr);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final shape = screen.height < 480 && screen.width > 1.2 * screen.height
        ? _Shape.sideways
        : screen.width < 600
        ? _Shape.phone
        // Tablets have the sizes of a computer, but no room for everything side by side.
        : screen.width < 960
        ? _Shape.tablet
        : _Shape.computer;
    final isSmall = shape == .phone || shape == .sideways;
    return _stage.page(
      isSmall: isSmall,
      isLow: shape == .sideways,
      builder: (constraints) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1208),
        child: Padding(
          padding: isSmall ? const .fromLTRB(14, _smallTop, 14, _smallBottom) : const .fromLTRB(24, 20, 24, 20),
          child: _content(
            shape,
            constraints.maxHeight - MediaQuery.paddingOf(context).vertical - _smallTop - _smallBottom,
          ),
        ),
      ),
    );
  }

  void _toggleButtons() {
    _controller.toggleButtons();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_buttonsKey.currentContext case final buttons?) {
        Scrollable.ensureVisible(buttons, alignmentPolicy: .keepVisibleAtEnd);
      }
    });
  }

  static const _smallTop = 8.0;
  static const _smallBottom = 6.0;

  /// Everything but the background. [height] is what a phone has room for without scrolling.
  Widget _content(_Shape shape, double height) {
    final isSmall = shape == .phone || shape == .sideways;
    Widget live(Widget Function() build) => ListenableBuilder(listenable: _controller, builder: (_, _) => build());

    // Exact sizes on phones, so the staff can take all that is left, and stays put when the star says more.
    const optionsHeight = 44.0;
    const starHeight = 62.0;
    const gap = 6.0;
    final star = live(
      () => Semantics(
        button: true,
        label: '${_controller.hasButtons ? 'Hide' : 'Show'} buttons to move and remove notes',
        onTap: _toggleButtons,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: .opaque,
          onTap: _toggleButtons,
          child: SizedBox(key: _stage.star, width: isSmall ? 92 : 160, height: isSmall ? starHeight : 124),
        ),
      ),
    );
    final bubble = live(() => _controller.isPlaying ? _progress(isSmall ? 20 : 26) : _bubble(isSmall ? 18 : 24));
    final hints = live(
      () => Column(
        crossAxisAlignment: .start,
        children: [
          if (_controller.hasButtons)
            Padding(
              key: _buttonsKey,
              padding: const .only(top: 10),
              child: NoteButtons(_controller, fontSize: isSmall ? 20 : 24),
            ),
          if (_controller.selectionShown.value)
            Padding(
              padding: const .only(top: 14),
              child: KeyHints(_words, fontSize: isSmall ? 18 : 21),
            ),
        ],
      ),
    );
    Widget staff([double room = double.infinity]) => LayoutBuilder(
      builder: (_, constraints) {
        _controller.resize(Size(constraints.maxWidth, room));
        return live(_drawStaff);
      },
    );

    return Column(
      crossAxisAlignment: .start,
      children: switch (shape) {
        .sideways => [
          Row(
            crossAxisAlignment: .start,
            spacing: 14,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    SizedBox(
                      height: starHeight,
                      child: Row(
                        spacing: 12,
                        children: [
                          // Shrinks for people who read with large letters.
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 214),
                            child: live(() => _meters(isSmall: true)),
                          ),
                          // The smallest phones have no room for words here.
                          Expanded(
                            child: LayoutBuilder(
                              builder: (_, constraints) => constraints.maxWidth < 150 ? const SizedBox() : bubble,
                            ),
                          ),
                          star,
                        ],
                      ),
                    ),
                    staff(height - starHeight),
                  ],
                ),
              ),
              SizedBox(
                width: 180,
                child: Column(
                  spacing: 14,
                  children: [
                    live(() => _buttons(isSmall: true)),
                    _palette(isSmall: true, perRow: 3),
                  ],
                ),
              ),
            ],
          ),
          hints,
        ],
        .phone => [
          SizedBox(
            height: optionsHeight,
            child: live(() => _options(shape)),
          ),
          const SizedBox(height: gap),
          staff(height - optionsHeight - starHeight - Palette.smallHeight - 2 * gap),
          SizedBox(
            height: starHeight,
            child: Row(
              children: [
                Expanded(child: bubble),
                star,
              ],
            ),
          ),
          const SizedBox(height: gap),
          _palette(isSmall: true),
          hints,
        ],
        .tablet => [
          live(() => _options(shape)),
          const SizedBox(height: 46),
          staff(),
          Row(
            children: [
              Expanded(child: bubble),
              star,
            ],
          ),
          const SizedBox(height: 14),
          _palette(isSmall: false),
          hints,
        ],
        .computer => [
          live(() => _options(shape)),
          const SizedBox(height: 46),
          staff(),
          Row(
            children: [
              Expanded(flex: 5, child: _palette(isSmall: false)),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: bubble),
              star,
            ],
          ),
          hints,
        ],
      },
    );
  }

  // These shrink rather than run off the side, for people who read with large letters.

  Widget _options(_Shape shape) => Row(
    mainAxisAlignment: .spaceBetween,
    spacing: 6,
    children: [
      Flexible(
        child: _meters(isSmall: shape == .phone, hasTitle: MediaQuery.widthOf(context) >= 720),
      ),
      Flexible(child: _buttons(isSmall: shape == .phone)),
    ],
  );

  Widget _meters({required bool isSmall, bool hasTitle = false}) => FittedBox(
    fit: .scaleDown,
    alignment: .centerLeft,
    child: Row(
      spacing: 6,
      children: [
        BackArrow(widget.content.app('back')),
        if (hasTitle)
          Padding(
            padding: const .only(left: 8, right: 14),
            child: Semantics(
              headingLevel: 1,
              child: Text(
                widget.content.entry('free-play').title,
                style: const TextStyle(fontSize: 48, height: 1, color: cream),
              ),
            ),
          ),
        for (final meter in Meter.values)
          Semantics(
            selected: _controller.score.meter == meter,
            child: PixelButton(
              '${meter.beats}/4',
              fontSize: isSmall ? 21 : 24,
              colors: _controller.score.meter == meter ? pickedBox : quietBox,
              onPressed: _controller.canUse(meter) ? () => _controller.setMeter(meter) : null,
            ),
          ),
      ],
    ),
  );

  Widget _buttons({required bool isSmall}) => FittedBox(
    fit: .scaleDown,
    alignment: .centerRight,
    child: Row(
      spacing: 6,
      children: [
        PixelButton(_words('start over'), fontSize: isSmall ? 21 : 24, onPressed: _controller.startOver),
        // Wide enough for either word, so nothing moves when they change places.
        SizedBox(
          width: isSmall ? 66 : 100,
          child: PixelButton(
            _controller.isPlaying ? _words('stop') : _words('play'),
            fontSize: isSmall ? 21 : 24,
            colors: goldBox,
            onPressed: _controller.isPlaying
                ? _controller.stop
                : _controller.score.notes.isEmpty
                ? null
                : _controller.play,
          ),
        ),
      ],
    ),
  );

  /// What the star has to say.
  Widget _bubble(double size) {
    final isRefused = _controller.trouble != null;
    return Padding(
      padding: const .only(right: 14),
      child: CustomPaint(
        painter: const BubblePainter(),
        child: Container(
          constraints: BoxConstraints(minHeight: size * 2.9),
          alignment: .center,
          padding: const .fromLTRB(12, 5, 12, 9),
          child: Text(
            _starText,
            textAlign: .center,
            style: TextStyle(fontSize: size, height: 1.05, color: isRefused ? const Color(0xFFB3123A) : darkInk),
          ),
        ),
      ),
    );
  }

  Widget _progress(double size) => ListenableBuilder(
    listenable: _controller.frames,
    builder: (_, _) {
      final score = _controller.score;
      final bar = ((_controller.playhead ?? 0) ~/ score.meter.ticks + 1).clamp(1, score.bars);
      return Text(
        _words('playing', {'bar': bar, 'count': score.bars}),
        textAlign: .center,
        style: TextStyle(fontSize: size, height: 1.1, color: soft),
      );
    },
  );

  /// Names the note in the hand, and says what letting go would do when that isn't plain to see.
  String get _starText {
    final drag = _controller.drag;
    if (drag == null || !drag.hasMoved) {
      if (_controller.outcome case final outcome?) return outcome.text;
      if (!_controller.showsSelection) return _words('start');
      final note = _controller.selected;
      if (note == null) {
        return _controller.hasButtons ? _words('empty with buttons') : _words('empty with keys');
      }
      return '${_words('note', {'letter': note.letter, 'place': placeName(note.place)})} ${_sentence(_controller.score.timeName(note.start))}';
    }
    final landing = drag.landing;
    if (landing == null) return drag.isNew ? _words('put back') : _words('throw away');
    if (_controller.trouble case final trouble?) return trouble;
    final landed = drag.result!.note(drag.note.id)!;
    final over = landing.over == null ? '' : drag.base.note(landing.over!)!.letter;
    final more = switch (landing.kind) {
      .replace => _words('replaces', {'letter': over}),
      .insert when landing.over != null => _words('hold to replace', {'letter': over}),
      _ => _sentence(_controller.score.timeName(landed.start)),
    };
    return '${_words('note', {'letter': landed.letter, 'place': placeName(landed.place)})} $more';
  }

  static String _sentence(String text) => '${text[0].toUpperCase()}${text.substring(1)}.';

  Widget _drawStaff() {
    final count = _controller.score.notes.length;
    return StaffView(
      _stage,
      label:
          'Staff in ${_controller.score.meter.beats}/4 with ${count == 1 ? '1 note' : '$count notes'}. '
          'Left and right choose a note, and up and down change its pitch. Shift with left or right moves it. '
          '1 to 6 set its length. Enter adds a note after it, Delete removes it, and Space plays. '
          'The star after the staff shows buttons that do the same.',
    );
  }

  Widget _palette({required bool isSmall, int perRow = 6}) =>
      Palette(_stage, NoteValue.values, isSmall: isSmall, perRow: perRow);
}
