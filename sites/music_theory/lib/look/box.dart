import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'colors.dart';

/// The colors of a [PixelBox]: its middle, the edge it seems to stand on, and the line around it.
typedef BoxColors = ({Color fill, Color edge, Color? line});

const quietBox = (fill: Color(0xFF33225C), edge: Color(0xFF1B1034), line: null);
const pickedBox = (fill: cream, edge: Color(0xFFA88BE8), line: null);
const goldBox = (fill: Color(0xFFFFD766), edge: Color(0xFFB9782F), line: null);
const noteBox = (fill: Color(0xFF1B1238), edge: Color(0xFF6F5BAA), line: Color(0xFF6F5BAA));
const bubbleBox = (fill: Color(0xFFFFF7E6), edge: Color(0xFFD9C7F2), line: null);
const darkInk = Color(0xFF241640);

/// A box with stepped corners.
class PixelBox extends CustomPainter {
  const PixelBox(this.colors, {this.focused = false});

  final BoxColors colors;
  final bool focused;

  static Path _shape(Rect box) {
    Rect inset(double x, double y) => Rect.fromLTRB(box.left + x, box.top + y, box.right - x, box.bottom - y);
    return Path()
      ..addRect(inset(3 * pixel, 0))
      ..addRect(inset(pixel, pixel))
      ..addRect(inset(0, 3 * pixel));
  }

  @override
  void paint(Canvas canvas, Size size) => paintOn(canvas, Offset.zero & size);

  void paintOn(Canvas canvas, Rect box) {
    if (focused) canvas.drawPath(_shape(box.inflate(2 * pixel)), flat(gold));
    if (focused) canvas.drawPath(_shape(box.inflate(pixel)), flat(sky));
    canvas.drawPath(_shape(box), flat(colors.edge));
    final line = colors.line == null ? 0.0 : pixel;
    canvas.drawPath(
      _shape(Rect.fromLTRB(box.left + line, box.top + line, box.right - line, box.bottom - 2 * pixel)),
      flat(colors.fill),
    );
  }

  @override
  bool shouldRepaint(PixelBox oldDelegate) => oldDelegate.colors != colors || oldDelegate.focused != focused;
}

class PixelButton extends StatelessWidget {
  const PixelButton(this.label, {required this.onPressed, this.colors = quietBox, this.fontSize = 24, super.key});

  final String label;
  final VoidCallback? onPressed;
  final BoxColors colors;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = colors == quietBox ? cream : darkInk;
    return TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        padding: WidgetStatePropertyAll(.fromLTRB(fontSize * .55, 0, fontSize * .55, 4)),
        tapTargetSize: .shrinkWrap,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        foregroundColor: .resolveWith((states) => states.contains(WidgetState.disabled) ? staffLine : color),
        textStyle: WidgetStatePropertyAll(TextStyle(fontFamily: 'Jersey 15', fontSize: fontSize, height: 1)),
        backgroundBuilder: (_, states, child) => CustomPaint(
          painter: PixelBox(
            states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)
                ? (fill: Color.lerp(colors.fill, Colors.white, .15)!, edge: colors.edge, line: colors.line)
                : colors,
            focused: states.contains(WidgetState.focused),
          ),
          child: child,
        ),
      ),
      child: Text(label, maxLines: 1, softWrap: false),
    );
  }
}
