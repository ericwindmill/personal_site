import 'package:material_ui/material_ui.dart';

import '../music/score.dart';
import '../sound/sound.dart';
import 'controller.dart';
import 'grab.dart';
import 'painters.dart';

export 'painters.dart' show ink;

/// A staff to play with: drag notes on, off and around.
class Sandbox extends StatefulWidget {
  const Sandbox({required this.sound, super.key});

  final Sound sound;

  @override
  State<Sandbox> createState() => _SandboxState();
}

class _SandboxState extends State<Sandbox> with SingleTickerProviderStateMixin {
  late final _controller = StaffController(this, widget.sound);
  final _page = GlobalKey();
  final _staff = GlobalKey();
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

  RenderBox get _staffBox => _staff.currentContext!.findRenderObject()! as RenderBox;

  Offset _onStaff(Offset global) => _staffBox.globalToLocal(global);

  Widget _grab({required bool Function(PointerDownEvent event) onGrab, required Widget child}) => Grab(
    onGrab: onGrab,
    onMove: (position) => _controller.moveTo(_onStaff(position)),
    onDrop: _controller.drop,
    onCancel: _controller.cancel,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.widthOf(context) <= 600;
    return SafeArea(
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Stack(
              key: _page,
              children: [
                Padding(
                  padding: isNarrow ? const .fromLTRB(10, 10, 10, 24) : const .fromLTRB(16, 16, 16, 32),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      ListenableBuilder(listenable: _controller, builder: (_, _) => _options()),
                      SizedBox(height: isNarrow ? 6 : 16),
                      ListenableBuilder(listenable: _controller, builder: (_, _) => _readout(isNarrow ? 14 : 16)),
                      LayoutBuilder(
                        builder: (_, constraints) {
                          _controller.resize(constraints.maxWidth);
                          return ListenableBuilder(listenable: _controller, builder: (_, _) => _drawStaff());
                        },
                      ),
                      const SizedBox(height: 12),
                      _palette(isNarrow ? 10 : 12),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: HeldPainter(
                          _controller,
                          () => _staffBox.localToGlobal(.zero, ancestor: _page.currentContext!.findRenderObject()),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _options() {
    Widget choice(String label, VoidCallback? onPressed, {bool isOn = false}) => OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 38),
        padding: const .symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: .circular(6)),
        side: BorderSide(color: isOn ? ink : const Color(0xFFBBBBBB)),
        backgroundColor: isOn ? ink : Colors.white,
        foregroundColor: isOn ? Colors.white : ink,
      ),
      child: Text(label),
    );

    return Wrap(
      spacing: 6,
      runSpacing: 10,
      children: [
        for (final meter in Meter.values)
          choice(
            '${meter.beats}/4',
            _controller.canUse(meter) ? () => _controller.setMeter(meter) : null,
            isOn: _controller.score.meter == meter,
          ),
        const SizedBox(width: 12),
        choice('Start over', _controller.startOver),
        if (_controller.isPlaying)
          choice('Stop', _controller.stop, isOn: true)
        else
          choice('Play', _controller.score.notes.isEmpty ? null : _controller.play),
      ],
    );
  }

  Widget _readout(double size) {
    final isRefused = _controller.drag?.isRefused ?? false;
    return SizedBox(
      height: size * 2.8,
      child: Align(
        alignment: .bottomLeft,
        child: Text(
          _words,
          style: TextStyle(
            fontSize: size,
            height: 1.35,
            color: isRefused ? bad : ink,
            fontWeight: isRefused ? .bold : .normal,
            fontFeatures: const [.tabularFigures()],
          ),
        ),
      ),
    );
  }

  /// What the drag in progress would do.
  String get _words {
    final drag = _controller.drag;
    if (drag == null || !drag.hasMoved) return 'Drag a note onto the staff, or move the ones that are there.';
    final landing = drag.landing;
    if (landing == null) return drag.isNew ? 'Let go to put it back.' : 'Let go to remove it. A rest takes its place.';
    if (drag.isRefused) {
      final count = drag.overflowing.length;
      return 'No room: ${count == 1 ? '1 note' : '$count notes'} would fall off the end.';
    }
    final landed = drag.result!.note(drag.note.id)!;
    final perBar = _controller.score.meter.ticks;
    final what = switch (landing.kind) {
      .replace => 'replaces ${drag.base.note(landing.over!)!.name}',
      .insert when landing.over != null => 'goes before the next note. Hold still to replace it',
      .insert => 'goes in between',
      .fill => 'fills the rest',
      .home => 'same place in time',
    };
    return '${landed.name} ${landed.value.label}, bar ${landed.start ~/ perBar + 1}, '
        'beat ${beats(landed.start % perBar + ticksPerBeat)}: $what.';
  }

  Widget _drawStaff() {
    final layout = _controller.layout;
    return Semantics(
      label: 'A staff with ${_controller.score.notes.length} notes',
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
                  RepaintBoundary(child: CustomPaint(painter: EmptyStaffPainter(layout))),
                  RepaintBoundary(child: CustomPaint(painter: MusicPainter(_controller))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _palette(double fontSize) {
    return Stack(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 654),
          child: Row(
            spacing: 6,
            children: [
              for (final value in NoteValue.values)
                Expanded(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: _grab(
                      onGrab: (event) =>
                          _controller.pickNew(value, _onStaff(event.position), isTouch: event.kind == .touch),
                      child: _Source(value, fontSize: fontSize, key: ValueKey(value)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (_, _) {
                final drag = _controller.drag;
                if (drag == null || !drag.hasMoved || drag.isNew) return const SizedBox();
                final color = drag.landing == null ? bad : const Color(0xFF999999);
                return Container(
                  alignment: .center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .93),
                    border: .all(color: color, width: 2),
                    borderRadius: .circular(8),
                  ),
                  child: Text('Drop here to remove', style: TextStyle(color: drag.landing == null ? bad : ink)),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// A note in the palette.
class _Source extends StatelessWidget {
  const _Source(this.value, {required this.fontSize, super.key});

  final NoteValue value;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 98,
      padding: const .symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        border: .all(color: const Color(0xFFDDDDDD)),
        borderRadius: .circular(8),
      ),
      child: Column(
        children: [
          CustomPaint(size: const Size(36, 50), painter: _SourcePainter(value)),
          Expanded(
            child: Center(
              child: Text(
                value.label,
                textAlign: .center,
                style: TextStyle(fontSize: fontSize, height: 1.1, color: ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourcePainter extends CustomPainter {
  const _SourcePainter(this.value);

  final NoteValue value;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(18, 40);
    paintNote(canvas, value, space: 10, tip: -35);
  }

  @override
  bool shouldRepaint(_SourcePainter oldDelegate) => oldDelegate.value != value;
}
