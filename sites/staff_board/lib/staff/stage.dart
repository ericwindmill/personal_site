import 'package:material_ui/material_ui.dart';

import '../look/art.dart';
import 'controller.dart';
import 'grab.dart';
import 'keys.dart';
import 'painters.dart';

/// Where the staff and the star are on a page, so the star can fly to the music and notes can cross the whole page.
class Stage {
  Stage(this.controller, this.art) {
    controller.home = _home;
  }

  final StaffController controller;
  final Art art;

  final _page = GlobalKey();
  final _staff = GlobalKey();

  /// Goes on the place where the star sits.
  final star = GlobalKey();

  static RenderBox _box(GlobalKey key) => key.currentContext!.findRenderObject()! as RenderBox;

  Offset onStaff(Offset global) => _box(_staff).globalToLocal(global);

  Offset _staffOffset() => _box(_staff).localToGlobal(.zero, ancestor: _box(_page));

  Offset _home() {
    final star = _box(this.star);
    // The middle of the star is below the middle of its picture, because of the nightcap.
    return star.localToGlobal(star.size.center(Offset(0, star.size.height * .09)), ancestor: _box(_page)) -
        _staffOffset();
  }

  /// Lets [child] be dragged over the staff.
  Widget grab({required bool Function(PointerDownEvent event) onGrab, required Widget child}) => Grab(
    onGrab: onGrab,
    onMove: (position) => controller.moveTo(onStaff(position)),
    onDrop: controller.drop,
    onCancel: controller.cancel,
    child: child,
  );

  /// The night with [child] in front of it. It scrolls when that is taller than the screen.
  Widget page({
    required bool isSmall,
    required bool isLow,
    required Widget Function(BoxConstraints constraints) builder,
  }) => LayoutBuilder(
    builder: (_, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth, minHeight: constraints.maxHeight),
        child: Stack(
          key: _page,
          alignment: .topCenter,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: SkyPainter(art, () => _staffOffset() & _box(_staff).size)),
              ),
            ),
            _overlay(TailPainter(controller, art, _staffOffset)),
            SafeArea(child: builder(constraints)),
            _overlay(AbovePainter(controller, art, _staffOffset, isSmall: isSmall, isLow: isLow)),
          ],
        ),
      ),
    ),
  );

  /// Puts [child] where the staff would be, for a page without one.
  Widget insteadOfStaff({required Size size, required Widget child}) =>
      SizedBox.fromSize(key: _staff, size: size, child: child);

  Widget _overlay(CustomPainter painter) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(child: CustomPaint(painter: painter)),
    ),
  );
}

/// The staff itself, with everything that can be done on it.
class StaffView extends StatefulWidget {
  const StaffView(this.stage, {required this.label, super.key});

  final Stage stage;

  /// What screen readers say about the staff as a whole.
  final String label;

  @override
  State<StaffView> createState() => _StaffViewState();
}

class _StaffViewState extends State<StaffView> {
  final _isOverNote = ValueNotifier(false);

  @override
  void dispose() {
    _isOverNote.dispose();
    super.dispose();
  }

  // A drag tells its listeners about every move. These don't depend on it, and an unchanged widget costs nothing.
  StaffKeys? _keys;
  Object? _keysFor;

  StaffKeys _staffKeys(StaffController controller) {
    final state = (controller.score, controller.layout, controller.setup, controller.selected, controller.hasFocus);
    if (_keysFor == state) return _keys!;
    _keysFor = state;
    return _keys = StaffKeys(controller);
  }

  @override
  Widget build(BuildContext context) {
    final StaffView(stage: Stage(:controller, :art) && stage, :label) = widget;
    final layout = controller.layout;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: MouseRegion(
        onHover: (event) => _isOverNote.value = switch (controller.pieceAt(event.localPosition)) {
          final piece? => controller.canMove(piece.note.id),
          null => false,
        },
        child: ValueListenableBuilder(
          valueListenable: _isOverNote,
          builder: (_, isOverNote, child) =>
              MouseRegion(cursor: isOverNote ? SystemMouseCursors.grab : .defer, child: child),
          child: stage.grab(
            onGrab: (event) => controller.pickUp(stage.onStaff(event.position)),
            child: SizedBox(
              key: stage._staff,
              width: layout.width,
              height: layout.height,
              child: Stack(
                fit: .expand,
                clipBehavior: .none,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: EmptyStaffPainter(
                        layout,
                        art,
                        hidesMeter: controller.setup.hidesMeter,
                        lit: controller.setup.litClefs,
                        signature: controller.score.key,
                        isKeyLit: controller.setup.litKey,
                      ),
                    ),
                  ),
                  RepaintBoundary(child: CustomPaint(painter: MusicPainter(controller, art))),
                  _staffKeys(controller),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
