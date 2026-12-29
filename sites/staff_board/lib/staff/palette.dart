import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../music/score.dart';
import 'painters.dart';
import 'stage.dart';

/// Boxes with a note of each length, to drag onto the staff. A note from the staff can be dropped on them to remove it.
class Palette extends StatelessWidget {
  const Palette(this.stage, this.values, {required this.isSmall, this.perRow = 6, super.key});

  final Stage stage;
  final List<NoteValue> values;
  final bool isSmall;
  final int perRow;

  /// How tall the small boxes are.
  static const smallHeight = 78.0;

  Widget _source(NoteValue value) {
    final controller = stage.controller;
    return ValueListenableBuilder(
      valueListenable: controller.selectionShown,
      builder: (_, isShown, _) => _Source(
        value,
        stage.art,
        isSmall: isSmall,
        showsKey: isShown && controller.setup.isFree,
        onAdd: () => controller.addsOnTap ? controller.press(() => controller.add(value)) : controller.add(value),
        key: ValueKey(value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = stage.controller;
    final gap = isSmall ? 5.0 : 10.0;
    return Stack(
      children: [
        Column(
          spacing: gap,
          children: [
            for (var first = 0; first < values.length; first += perRow)
              Row(
                spacing: gap,
                children: [
                  for (final value in values.skip(first).take(perRow))
                    Expanded(
                      child: MouseRegion(
                        cursor: SystemMouseCursors.grab,
                        child: stage.grab(
                          onGrab: (event) =>
                              controller.pickNew(value, stage.onStaff(event.position), isTouch: event.kind == .touch),
                          child: _source(value),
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
              listenable: controller,
              builder: (_, _) {
                final drag = controller.drag;
                if (drag == null || !drag.hasMoved || drag.isNew) return const SizedBox();
                final color = drag.landing == null ? bad : noteBox.edge;
                return CustomPaint(
                  painter: PixelBox((fill: noteBox.fill, edge: color, line: color)),
                  child: Center(
                    child: Text(
                      controller.words('drop to remove'),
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
    final name = value.kind;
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
              height: isSmall ? Palette.smallHeight : 124,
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
