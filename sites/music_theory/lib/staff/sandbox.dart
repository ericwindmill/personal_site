import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../music/score.dart';
import '../sound/sound.dart';
import 'controller.dart';
import 'grab.dart';
import 'keys.dart';
import 'painters.dart';

/// A staff to play with: drag notes on, off and around.
class Sandbox extends StatefulWidget {
  const Sandbox({required this.art, required this.sound, super.key});

  final Art art;
  final Sound sound;

  @override
  State<Sandbox> createState() => _SandboxState();
}

class _SandboxState extends State<Sandbox> with SingleTickerProviderStateMixin {
  late final _controller = StaffController(this, widget.sound)
    ..home = _home
    ..announce = _announce;
  final _page = GlobalKey();
  final _staff = GlobalKey();
  final _star = GlobalKey();
  final _isOverNote = ValueNotifier(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.prefersStill = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    _isOverNote.dispose();
    super.dispose();
  }

  static RenderBox _box(GlobalKey key) => key.currentContext!.findRenderObject()! as RenderBox;

  Offset _onStaff(Offset global) => _box(_staff).globalToLocal(global);

  Offset _staffOffset() => _box(_staff).localToGlobal(.zero, ancestor: _box(_page));

  Offset _home() {
    final star = _box(_star);
    // The middle of the star is below the middle of its picture, because of the nightcap.
    return star.localToGlobal(star.size.center(Offset(0, star.size.height * .09)), ancestor: _box(_page)) -
        _staffOffset();
  }

  void _announce(String text) => SemanticsService.sendAnnouncement(View.of(context), text, .ltr);

  Widget _grab({required bool Function(PointerDownEvent event) onGrab, required Widget child}) => Grab(
    onGrab: onGrab,
    onMove: (position) => _controller.moveTo(_onStaff(position)),
    onDrop: _controller.drop,
    onCancel: _controller.cancel,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.widthOf(context) < 600;
    return LayoutBuilder(
      builder: (_, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth, minHeight: constraints.maxHeight),
          child: Stack(
            key: _page,
            alignment: .topCenter,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: SkyPainter(widget.art, () => _staffOffset() & _box(_staff).size)),
                ),
              ),
              _overlay(TailPainter(_controller, widget.art, _staffOffset)),
              SafeArea(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1208),
                  child: Padding(
                    padding: isNarrow ? const .fromLTRB(14, 10, 14, 6) : const .fromLTRB(24, 20, 24, 20),
                    child: _content(isNarrow: isNarrow),
                  ),
                ),
              ),
              _overlay(AbovePainter(_controller, widget.art, _staffOffset)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overlay(CustomPainter painter) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(child: CustomPaint(painter: painter)),
    ),
  );

  Widget _content({required bool isNarrow}) {
    // Tablets have the sizes of a computer, but no room for everything side by side.
    final isStacked = MediaQuery.widthOf(context) < 960;
    final star = SizedBox(key: _star, width: isNarrow ? 96 : 160, height: isNarrow ? 72 : 124);
    final bubble = ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => _controller.isPlaying ? _progress(isNarrow ? 20 : 26) : _bubble(isNarrow ? 19 : 24),
    );
    return Column(
      crossAxisAlignment: .start,
      children: [
        ListenableBuilder(
          listenable: _controller,
          builder: (_, _) => _options(isNarrow: isNarrow),
        ),
        SizedBox(height: isNarrow ? 6 : 14),
        ListenableBuilder(
          listenable: _controller,
          builder: (_, child) => AnimatedOpacity(
            // Makes way for the star.
            opacity: _controller.isPlaying ? 0 : 1,
            duration: Duration(milliseconds: _controller.prefersStill ? 0 : 200),
            child: child,
          ),
          child: _key(isNarrow: isNarrow),
        ),
        LayoutBuilder(
          builder: (_, constraints) {
            _controller.resize(constraints.maxWidth);
            return ListenableBuilder(listenable: _controller, builder: (_, _) => _drawStaff());
          },
        ),
        if (isStacked) ...[
          Row(
            children: [
              Expanded(child: bubble),
              star,
            ],
          ),
          SizedBox(height: isNarrow ? 6 : 14),
          _palette(isNarrow: isNarrow),
        ] else
          Row(
            children: [
              Expanded(flex: 5, child: _palette(isNarrow: false)),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: bubble),
              star,
            ],
          ),
        ListenableBuilder(
          listenable: _controller,
          builder: (_, _) => _controller.showsSelection
              ? Padding(
                  padding: const .only(top: 14),
                  child: KeyHints(fontSize: isNarrow ? 18 : 21),
                )
              : const SizedBox(),
        ),
      ],
    );
  }

  Widget _options({required bool isNarrow}) {
    final size = isNarrow ? 21.0 : 24.0;
    // Shrinks rather than runs off the side, for people who read with large letters.
    Widget group(Alignment side, List<Widget> children) => FittedBox(
      fit: .scaleDown,
      alignment: side,
      child: Row(spacing: 6, children: children),
    );

    return Row(
      mainAxisAlignment: .spaceBetween,
      spacing: 6,
      children: [
        Flexible(
          child: group(.centerLeft, [
            if (!isNarrow && MediaQuery.widthOf(context) >= 720)
              Padding(
                padding: const .only(right: 14),
                child: Semantics(
                  headingLevel: 1,
                  child: const Text(
                    'Make a tune',
                    style: TextStyle(fontSize: 48, height: 1, color: cream),
                  ),
                ),
              ),
            for (final meter in Meter.values)
              Semantics(
                selected: _controller.score.meter == meter,
                child: PixelButton(
                  '${meter.beats}/4',
                  fontSize: size,
                  colors: _controller.score.meter == meter ? pickedBox : quietBox,
                  onPressed: _controller.canUse(meter) ? () => _controller.setMeter(meter) : null,
                ),
              ),
          ]),
        ),
        Flexible(
          child: group(.centerRight, [
            PixelButton('Start over', fontSize: size, onPressed: _controller.startOver),
            // Wide enough for either word, so nothing moves when they change places.
            SizedBox(
              width: isNarrow ? 66 : 100,
              child: PixelButton(
                _controller.isPlaying ? 'Stop' : 'Play',
                fontSize: size,
                colors: goldBox,
                onPressed: _controller.isPlaying
                    ? _controller.stop
                    : _controller.score.notes.isEmpty
                    ? null
                    : _controller.play,
              ),
            ),
          ]),
        ),
      ],
    );
  }

  /// Which color is which letter.
  Widget _key({required bool isNarrow}) {
    return Semantics(
      label: 'Every letter has its own color',
      excludeSemantics: true,
      child: Center(
        child: FittedBox(
          fit: .scaleDown,
          child: Row(
            spacing: isNarrow ? 8 : 32,
            children: [
              for (var letter = 0; letter < 7; letter++)
                Row(
                  spacing: 5,
                  children: [
                    CustomPaint(
                      size: Size.square(isNarrow ? 28 : 40),
                      painter: KeyStarPainter(letter, widget.art, isSmall: isNarrow),
                    ),
                    Text(
                      'CDEFGAB'[letter],
                      style: TextStyle(fontSize: isNarrow ? 21 : 26, height: 1, color: letterColor(letter)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// What the star has to say.
  Widget _bubble(double size) {
    final isRefused = _controller.drag?.isRefused ?? _controller.outcome?.isTrouble ?? false;
    return Padding(
      padding: const .only(right: 14),
      child: CustomPaint(
        painter: const _BubblePainter(),
        child: Container(
          constraints: BoxConstraints(minHeight: size * 2.9),
          alignment: .center,
          padding: const .fromLTRB(12, 5, 12, 9),
          child: Text(
            _words,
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
        'Playing bar $bar of ${score.bars}',
        textAlign: .center,
        style: TextStyle(fontSize: size, height: 1.1, color: soft),
      );
    },
  );

  /// Names the note in the hand, and says what letting go would do when that isn't plain to see.
  String get _words {
    final drag = _controller.drag;
    if (drag == null || !drag.hasMoved) {
      if (_controller.outcome case final outcome?) return outcome.text;
      if (!_controller.showsSelection) return 'Drag a note onto the staff, or move the ones that are there.';
      final note = _controller.selected;
      if (note == null) return 'The staff is empty. Press 1 to 6 to add a note.';
      return 'That’s ${note.letter}, ${placeName(note.step)}. ${_sentence(_controller.score.timeName(note.start))}';
    }
    final landing = drag.landing;
    if (landing == null) return drag.isNew ? 'Let go to put it back.' : 'Let go to throw it away.';
    if (drag.isRefused) {
      final count = drag.overflowing.length;
      return 'No room! ${count == 1 ? '1 note' : '$count notes'} would fall off the end.';
    }
    final landed = drag.result!.note(drag.note.id)!;
    final over = landing.over == null ? null : drag.base.note(landing.over!)!.letter;
    final more = switch (landing.kind) {
      .replace => 'It replaces $over.',
      .insert when over != null => 'Hold still to replace $over.',
      _ => _sentence(_controller.score.timeName(landed.start)),
    };
    return 'That’s ${landed.letter}, ${placeName(landed.step)}. $more';
  }

  static String _sentence(String text) => '${text[0].toUpperCase()}${text.substring(1)}.';

  Widget _drawStaff() {
    final layout = _controller.layout;
    final count = _controller.score.notes.length;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label:
          'Staff in ${_controller.score.meter.beats}/4 with ${count == 1 ? '1 note' : '$count notes'}. '
          'Left and right choose a note, and up and down change its pitch. Shift with left or right moves it. '
          '1 to 6 set its length. Enter adds a note after it, Delete removes it, and Space plays.',
      child: MouseRegion(
        onHover: (event) => _isOverNote.value = _controller.pieceAt(event.localPosition) != null,
        child: ValueListenableBuilder(
          valueListenable: _isOverNote,
          builder: (_, isOverNote, child) =>
              MouseRegion(cursor: isOverNote ? SystemMouseCursors.grab : .defer, child: child),
          child: _grab(
            onGrab: (event) => _controller.pickUp(_onStaff(event.position)),
            child: SizedBox(
              key: _staff,
              width: layout.width,
              height: layout.height,
              child: Stack(
                fit: .expand,
                clipBehavior: .none,
                children: [
                  RepaintBoundary(child: CustomPaint(painter: EmptyStaffPainter(layout, widget.art))),
                  RepaintBoundary(child: CustomPaint(painter: MusicPainter(_controller, widget.art))),
                  _staffKeys(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // A drag tells its listeners about every move. These two don't depend on it, and an unchanged widget costs nothing.
  StaffKeys? _keys;
  Object? _keysFor;

  StaffKeys _staffKeys() {
    final state = (_controller.score, _controller.layout, _controller.selected, _controller.hasFocus);
    if (_keysFor == state) return _keys!;
    _keysFor = state;
    return _keys = StaffKeys(_controller);
  }

  Widget _source(NoteValue value, {required bool isNarrow}) => ValueListenableBuilder(
    valueListenable: _controller.selectionShown,
    builder: (_, showsKey, _) => _Source(
      value,
      widget.art,
      isNarrow: isNarrow,
      showsKey: showsKey,
      onAdd: () => _controller.add(value),
      key: ValueKey(value),
    ),
  );

  Widget _palette({required bool isNarrow}) {
    return Stack(
      children: [
        Row(
          spacing: isNarrow ? 5 : 10,
          children: [
            for (final value in NoteValue.values)
              Expanded(
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: _grab(
                    onGrab: (event) =>
                        _controller.pickNew(value, _onStaff(event.position), isTouch: event.kind == .touch),
                    child: _source(value, isNarrow: isNarrow),
                  ),
                ),
              ),
          ],
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (_, _) {
                final drag = _controller.drag;
                if (drag == null || !drag.hasMoved || drag.isNew) return const SizedBox();
                final color = drag.landing == null ? bad : noteBox.edge;
                return CustomPaint(
                  painter: PixelBox((fill: noteBox.fill, edge: color, line: color)),
                  child: Center(
                    child: Text(
                      'Drop here to remove',
                      style: TextStyle(fontSize: isNarrow ? 22 : 26, height: 1, color: cream),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// A note in the palette. A press adds it after the selected note, for people who don't drag.
class _Source extends StatefulWidget {
  const _Source(
    this.value,
    this.art, {
    required this.isNarrow,
    required this.showsKey,
    required this.onAdd,
    super.key,
  });

  final NoteValue value;
  final Art art;
  final bool isNarrow;

  /// Whether to show the key that sets this length.
  final bool showsKey;
  final VoidCallback onAdd;

  @override
  State<_Source> createState() => _SourceState();
}

class _SourceState extends State<_Source> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final _Source(:value, :art, :isNarrow, :onAdd) = widget;
    final space = isNarrow ? 10.0 : 14.0;
    final name = value.label.replaceFirst(' note', '');
    return FocusableActionDetector(
      includeFocusSemantics: false,
      onShowFocusHighlight: (isFocused) => setState(() => _isFocused = isFocused),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onAdd()),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => onAdd()),
      },
      child: Builder(
        builder: (context) => Semantics(
          button: true,
          label: 'Add ${value.withArticle}',
          focusable: true,
          focused: Focus.of(context).hasPrimaryFocus,
          onFocus: Focus.of(context).requestFocus,
          onTap: onAdd,
          // Lets the pointer through to the staff's own drags. Otherwise the web holds every press back for a moment,
          // to see if it is a click.
          hitTestBehavior: .transparent,
          excludeSemantics: true,
          child: CustomPaint(
            painter: PixelBox(noteBox, focused: _isFocused),
            child: SizedBox(
              height: isNarrow ? 82 : 124,
              child: Stack(
                fit: .expand,
                children: [
                  if (widget.showsKey)
                    Positioned(
                      left: isNarrow ? 6 : 9,
                      top: isNarrow ? 4 : 7,
                      child: Text(
                        '${value.index + 1}',
                        style: TextStyle(fontSize: isNarrow ? 16 : 21, height: 1, color: gold),
                      ),
                    ),
                  Column(
                    children: [
                      SizedBox(height: isNarrow ? 4 : 14),
                      CustomPaint(size: Size(3 * space, 4.2 * space), painter: NoteIconPainter(value, art, space)),
                      Expanded(
                        child: Center(
                          child: Text(
                            '${name[0].toUpperCase()}${name.substring(1)}',
                            textAlign: .center,
                            style: TextStyle(fontSize: isNarrow ? 16 : 21, height: .85, color: cream),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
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

/// A light box, with two loose pixels that lead to the star.
class _BubblePainter extends CustomPainter {
  const _BubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const PixelBox(bubbleBox).paint(canvas, size);
    final paint = flat(bubbleBox.fill);
    final y = snap(size.height * .6);
    canvas
      ..drawRect(Rect.fromLTWH(snap(size.width) + 2 * pixel, y, 3 * pixel, 3 * pixel), paint)
      ..drawRect(Rect.fromLTWH(snap(size.width) + 7 * pixel, y + 2 * pixel, pixel, pixel), paint);
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => false;
}
