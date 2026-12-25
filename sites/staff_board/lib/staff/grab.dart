import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Lets a child be dragged from the first touch.
///
/// The usual drag gestures wait to see whether the page wants to scroll instead. This claims the pointer as soon as
/// [onGrab] says there is something under it, and leaves it to the page when there isn't.
class Grab extends StatelessWidget {
  const Grab({
    super.key,
    required this.onGrab,
    required this.onMove,
    required this.onDrop,
    required this.onCancel,
    required this.child,
  });

  final bool Function(PointerDownEvent event) onGrab;

  /// With where the pointer is on the screen.
  final ValueChanged<Offset> onMove;
  final VoidCallback onDrop;
  final VoidCallback onCancel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: .opaque,
      gestures: {
        _GrabRecognizer: GestureRecognizerFactoryWithHandlers<_GrabRecognizer>(
          _GrabRecognizer.new,
          (recognizer) => recognizer.grab = this,
        ),
      },
      child: child,
    );
  }
}

class _GrabRecognizer extends OneSequenceGestureRecognizer {
  late Grab grab;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton || !grab.onGrab(event)) return;
    startTrackingPointer(event.pointer, event.transform);
    resolve(.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    switch (event) {
      case PointerMoveEvent():
        grab.onMove(event.position);
      case PointerUpEvent():
        grab.onDrop();
      case PointerCancelEvent():
        grab.onCancel();
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'grab';
}
