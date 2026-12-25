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

/// How the page is arranged.
enum _Shape { phone, sideways, tablet, computer }

/// How tall the boxes with notes are on a phone.
const _smallBoxHeight = 78.0;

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
  final _buttonsKey = GlobalKey();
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
                    padding: isSmall
                        ? const .fromLTRB(14, _smallTop, 14, _smallBottom)
                        : const .fromLTRB(24, 20, 24, 20),
                    child: _content(
                      shape,
                      constraints.maxHeight - MediaQuery.paddingOf(context).vertical - _smallTop - _smallBottom,
                    ),
                  ),
                ),
              ),
              _overlay(
                AbovePainter(_controller, widget.art, _staffOffset, isSmall: isSmall, isLow: shape == .sideways),
              ),
            ],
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

  Widget _overlay(CustomPainter painter) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(child: CustomPaint(painter: painter)),
    ),
  );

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
          child: SizedBox(key: _star, width: isSmall ? 92 : 160, height: isSmall ? starHeight : 124),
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
              child: KeyHints(fontSize: isSmall ? 18 : 21),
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
                            constraints: const BoxConstraints(maxWidth: 170),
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
          staff(height - optionsHeight - starHeight - _smallBoxHeight - 2 * gap),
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
        if (hasTitle)
          Padding(
            padding: const .only(right: 14),
            child: Semantics(
              headingLevel: 1,
              child: const Text(
                'Staff Board',
                style: TextStyle(fontSize: 48, height: 1, color: cream),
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
        PixelButton('Start over', fontSize: isSmall ? 21 : 24, onPressed: _controller.startOver),
        // Wide enough for either word, so nothing moves when they change places.
        SizedBox(
          width: isSmall ? 66 : 100,
          child: PixelButton(
            _controller.isPlaying ? 'Stop' : 'Play',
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
      if (note == null) {
        return 'The staff is empty. ${_controller.hasButtons ? 'Tap a box' : 'Press 1 to 6'} to add a note.';
      }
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
          '1 to 6 set its length. Enter adds a note after it, Delete removes it, and Space plays. '
          'The star after the staff shows buttons that do the same.',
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

  Widget _source(NoteValue value, {required bool isSmall}) => ValueListenableBuilder(
    valueListenable: _controller.selectionShown,
    builder: (_, showsKey, _) => _Source(
      value,
      widget.art,
      isSmall: isSmall,
      showsKey: showsKey,
      onAdd: () => _controller.hasButtons ? _controller.press(() => _controller.add(value)) : _controller.add(value),
      key: ValueKey(value),
    ),
  );

  Widget _palette({required bool isSmall, int perRow = 6}) {
    final gap = isSmall ? 5.0 : 10.0;
    return Stack(
      children: [
        Column(
          spacing: gap,
          children: [
            for (var first = 0; first < NoteValue.values.length; first += perRow)
              Row(
                spacing: gap,
                children: [
                  for (final value in NoteValue.values.skip(first).take(perRow))
                    Expanded(
                      child: MouseRegion(
                        cursor: SystemMouseCursors.grab,
                        child: _grab(
                          onGrab: (event) =>
                              _controller.pickNew(value, _onStaff(event.position), isTouch: event.kind == .touch),
                          child: _source(value, isSmall: isSmall),
                        ),
                      ),
                    ),
                ],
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
                      style: TextStyle(fontSize: isSmall ? 22 : 26, height: 1, color: cream),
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
    required this.isSmall,
    required this.showsKey,
    required this.onAdd,
    super.key,
  });

  final NoteValue value;
  final Art art;
  final bool isSmall;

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
    final _Source(:value, :art, :isSmall, :onAdd) = widget;
    final space = isSmall ? 10.0 : 14.0;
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
              height: isSmall ? _smallBoxHeight : 124,
              child: Stack(
                fit: .expand,
                children: [
                  if (widget.showsKey)
                    Positioned(
                      left: isSmall ? 6 : 9,
                      top: isSmall ? 4 : 7,
                      child: Text(
                        '${value.index + 1}',
                        style: TextStyle(fontSize: isSmall ? 16 : 21, height: 1, color: gold),
                      ),
                    ),
                  Column(
                    children: [
                      SizedBox(height: isSmall ? 4 : 14),
                      CustomPaint(size: Size(3 * space, 4.2 * space), painter: NoteIconPainter(value, art, space)),
                      Expanded(
                        child: Center(
                          child: Text(
                            '${name[0].toUpperCase()}${name.substring(1)}',
                            textAlign: .center,
                            style: TextStyle(fontSize: isSmall ? 16 : 21, height: .85, color: cream),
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
