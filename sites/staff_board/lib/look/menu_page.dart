import 'package:material_ui/material_ui.dart';

import '../staff/painters.dart';
import 'art.dart';
import 'box.dart';
import 'colors.dart';

/// One of the things to choose from on a [MenuPage].
///
/// [note] is a word at its end, such as "Done". The one that [isNext] stands out. Without [onPressed], it can't be opened.
typedef MenuItem = ({String title, String about, String? mark, bool isNext, String? note, VoidCallback? onPressed});

/// Things to choose from that belong together, below a title that shows and hides them. [note] is at the end of the title.
typedef MenuChapter = ({String title, String note, List<MenuItem> items});

/// A page to choose where to go next: the first page, and the list of lessons.
class MenuPage extends StatefulWidget {
  const MenuPage({
    required this.art,
    required this.title,
    this.items = const [],
    this.chapters = const [],
    this.back,
    super.key,
  });

  final Art art;
  final String title;
  final List<MenuItem> items;

  /// Go below the [items]. The one with what is next starts open.
  final List<MenuChapter> chapters;

  /// Goes at the top of every page but the first.
  final BackArrow? back;

  /// The place of the chapter with what is next. It is -1 when there is none.
  int get _current => chapters.indexWhere((chapter) => chapter.items.any((item) => item.isNext));

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  /// The places of the chapters that are open.
  late var _open = {widget._current};

  @override
  void didUpdateWidget(MenuPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._current != widget._current) _open = {widget._current};
  }

  void _toggle(int chapter) => setState(() {
    if (!_open.remove(chapter)) _open.add(chapter);
  });

  @override
  Widget build(BuildContext context) {
    final MenuPage(:art, :title, :items, :chapters, :back) = widget;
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
                    for (final item in items) _Entry(item, isSmall: isSmall),
                    for (final (index, chapter) in chapters.indexed) ...[
                      _Heading(
                        chapter,
                        isOpen: _open.contains(index),
                        isSmall: isSmall,
                        onPressed: () => _toggle(index),
                      ),
                      if (_open.contains(index))
                        for (final item in chapter.items) _Entry(item, isSmall: isSmall),
                    ],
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

/// The title of a chapter, which shows and hides what is in it.
class _Heading extends StatelessWidget {
  const _Heading(this.chapter, {required this.isOpen, required this.isSmall, required this.onPressed});

  final MenuChapter chapter;
  final bool isOpen;
  final bool isSmall;
  final VoidCallback onPressed;

  static const _right = ['.#....', '.##...', '.###..', '.####.', '.###..', '.##...', '.#....'];
  static const _down = ['.......', '#######', '.#####.', '..###..', '...#...', '.......', '.......'];

  @override
  Widget build(BuildContext context) => PixelButton(
    chapter.title,
    isCard: true,
    onPressed: onPressed,
    // Inside the button, so that screen readers hear it as one thing.
    picture: Semantics(
      expanded: isOpen,
      child: Padding(
        padding: .fromLTRB(4, isSmall ? 12 : 14, 4, isSmall ? 12 : 14),
        child: Row(
          spacing: 14,
          children: [
            SizedBox(width: 16, child: PixelPicture(isOpen ? _down : _right)),
            Expanded(
              child: Text(
                chapter.title,
                style: TextStyle(fontSize: isSmall ? 26 : 32, height: 1, color: cream),
              ),
            ),
            Text(
              chapter.note,
              style: TextStyle(fontSize: isSmall ? 18 : 22, height: 1, color: soft),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Entry extends StatelessWidget {
  const _Entry(this.item, {required this.isSmall});

  final MenuItem item;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final (:title, :about, :mark, :isNext, :note, :onPressed) = item;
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
