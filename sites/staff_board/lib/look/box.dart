import 'package:material_ui/material_ui.dart';

import '../music/score.dart';
import 'art.dart';
import 'colors.dart';

/// The colors of a [PixelBox]: its middle, the edge it seems to stand on, and the line around it.
typedef BoxColors = ({Color fill, Color edge, Color? line});

const quietBox = (fill: Color(0xFF33225C), edge: Color(0xFF1B1034), line: null);
const pickedBox = (fill: cream, edge: Color(0xFFA88BE8), line: null);
const goldBox = (fill: Color(0xFFFFD766), edge: Color(0xFFB9782F), line: null);
const noteBox = (fill: Color(0xFF1B1238), edge: Color(0xFF6F5BAA), line: Color(0xFF6F5BAA));
const soonBox = (fill: Color(0xFF120C26), edge: Color(0xFF33285A), line: Color(0xFF33285A));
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

/// A light box, with two loose pixels that lead to the star.
class BubblePainter extends CustomPainter {
  const BubblePainter();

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
  bool shouldRepaint(BubblePainter oldDelegate) => false;
}

/// Goes back to the page this one was opened from.
class BackArrow extends StatelessWidget {
  const BackArrow(this.label, {super.key});

  /// For screen readers.
  final String label;

  static const _rows = ['...#...', '..##...', '.######', '#######', '.######', '..##...', '...#...'];

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: PixelButton(
      '',
      picture: const PixelPicture(_rows),
      onPressed: () {
        final navigator = Navigator.of(context);
        navigator.canPop() ? navigator.pop() : navigator.pushReplacementNamed('/');
      },
    ),
  );
}

/// A one-color picture, given as rows of pixels.
class PixelPicture extends StatelessWidget {
  const PixelPicture(this.rows, {super.key});

  final List<String> rows;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(rows.first.length * pixel, rows.length * pixel),
    painter: _PicturePainter(rows, DefaultTextStyle.of(context).style.color ?? cream),
  );
}

class _PicturePainter extends CustomPainter {
  const _PicturePainter(this.rows, this.color);

  final List<String> rows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (y, row) in rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        if (row[x] == '#') canvas.drawRect(Rect.fromLTWH(x * pixel, y * pixel, pixel, pixel), flat(color));
      }
    }
  }

  @override
  bool shouldRepaint(_PicturePainter oldDelegate) => oldDelegate.rows != rows || oldDelegate.color != color;
}

class PixelButton extends StatelessWidget {
  const PixelButton(
    this.label, {
    required this.onPressed,
    this.colors = quietBox,
    this.fontSize = 24,
    this.picture,
    this.focusNode,
    this.isCard = false,
    this.canWrap = false,
    this.autofocus = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final BoxColors colors;
  final double fontSize;

  /// Shown instead of the label.
  final Widget? picture;
  final FocusNode? focusNode;

  /// Whether to keep the stepped corners, for buttons with more than a word in them. Others are round at the ends.
  final bool isCard;

  /// Whether a label that is too wide goes on in a second line.
  final bool canWrap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final color = colors == quietBox ? cream : darkInk;
    return TextButton(
      onPressed: onPressed,
      focusNode: focusNode,
      autofocus: autofocus,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        padding: WidgetStatePropertyAll(
          .fromLTRB(fontSize * (canWrap ? .25 : .55), 0, fontSize * (canWrap ? .25 : .55), 4),
        ),
        shape: isCard ? const WidgetStatePropertyAll(RoundedRectangleBorder()) : null,
        tapTargetSize: .shrinkWrap,
        // The box changes color at once, so the words on it should too.
        animationDuration: .zero,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        foregroundColor: .resolveWith((states) => states.contains(WidgetState.disabled) ? staffLine : color),
        textStyle: WidgetStatePropertyAll(
          TextStyle(fontFamily: 'Jersey 15', fontSize: fontSize, height: canWrap ? .85 : 1),
        ),
        backgroundBuilder: (_, states, child) => CustomPaint(
          painter: PixelBox(
            !states.contains(WidgetState.disabled) &&
                    (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed))
                ? (fill: Color.lerp(colors.fill, Colors.white, .15)!, edge: colors.edge, line: colors.line)
                : colors,
            focused: states.contains(WidgetState.focused),
          ),
          child: child,
        ),
      ),
      child:
          picture ??
          Text(label, semanticsLabel: spoken(label), maxLines: canWrap ? 2 : 1, softWrap: canWrap, textAlign: .center),
    );
  }
}
