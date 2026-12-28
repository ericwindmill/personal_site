import 'package:material_ui/material_ui.dart';

import '../staff/painters.dart';
import 'art.dart';
import 'box.dart';
import 'colors.dart';

/// One of the things to choose from on a [MenuPage].
///
/// [note] is a word at its end, such as "Done". Without [onPressed], it can't be opened.
typedef MenuItem = ({String title, String about, String? mark, String? note, VoidCallback? onPressed});

/// A page to choose where to go next: the first page, and the list of lessons.
class MenuPage extends StatelessWidget {
  const MenuPage({required this.art, required this.title, required this.items, this.next, this.back, super.key});

  final Art art;
  final String title;
  final List<MenuItem> items;

  /// The place in [items] of the one that stands out.
  final int? next;

  /// Goes at the top of every page but the first.
  final BackArrow? back;

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.widthOf(context) < 600;
    return LayoutBuilder(
      builder: (_, constraints) => SingleChildScrollView(
        child: CustomPaint(
          painter: SkyPainter(art, () => .zero),
          child: Container(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            alignment: .topCenter,
            child: SafeArea(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 640),
                padding: isSmall ? const .fromLTRB(14, 8, 14, 60) : const .fromLTRB(24, 20, 24, 120),
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: isSmall ? 10 : 14,
                  children: [
                    // Takes its room on the first page too, so titles are at the same height everywhere.
                    SizedBox(
                      height: 44,
                      child: Align(alignment: .centerLeft, child: back),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            headingLevel: 1,
                            child: Text(
                              title,
                              style: TextStyle(fontSize: isSmall ? 48 : 72, height: .9, color: cream),
                            ),
                          ),
                        ),
                        CustomPaint(
                          size: isSmall ? const Size(94, 78) : const Size(162, 134),
                          painter: _StarPainter(art, isSmall: isSmall),
                        ),
                      ],
                    ),
                    for (final (index, item) in items.indexed) _Entry(item, isNext: index == next, isSmall: isSmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.item, {required this.isNext, required this.isSmall});

  final MenuItem item;
  final bool isNext;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final (:title, :about, :mark, :note, :onPressed) = item;
    final isOpen = onPressed != null;
    final quiet = isNext ? darkInk : soft;
    return PixelButton(
      title,
      colors: isNext
          ? goldBox
          : isOpen
          ? noteBox
          : soonBox,
      onPressed: onPressed,
      isCard: true,
      picture: Padding(
        padding: .fromLTRB(4, isSmall ? 12 : 16, 4, isSmall ? 12 : 16),
        child: Row(
          spacing: 18,
          children: [
            if (mark != null)
              Text(
                mark,
                style: TextStyle(fontSize: isSmall ? 40 : 52, height: 1, color: isNext ? darkInk : restColor),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 3,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: isSmall ? 26 : 32,
                      height: 1,
                      color: isNext
                          ? darkInk
                          : isOpen
                          ? cream
                          : restColor,
                    ),
                  ),
                  Text(
                    about,
                    style: TextStyle(fontSize: isSmall ? 18 : 22, height: 1.05, color: isOpen ? quiet : restColor),
                  ),
                ],
              ),
            ),
            if (note != null)
              Text(
                note,
                style: TextStyle(
                  fontSize: isSmall ? 20 : 24,
                  height: 1,
                  color: isNext
                      ? darkInk
                      : isOpen
                      ? gold
                      : restColor,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.art, {required this.isSmall});

  final Art art;
  final bool isSmall;

  @override
  void paint(Canvas canvas, Size size) =>
      art.draw(canvas, isSmall ? 'teach.5' : 'teach.9', size.center(Offset(0, size.height * .09)));

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => oldDelegate.isSmall != isSmall;
}
