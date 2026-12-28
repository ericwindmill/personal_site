import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../look/art.dart';
import '../look/box.dart';
import '../look/colors.dart';
import '../saved/saved.dart';
import 'vignette.dart';

/// Shows how the staff works, one [Vignette] at a time.
class Tutorial {
  const Tutorial({required this.content, required this.art, required this.saved});

  final Content content;
  final Art art;
  final Saved saved;

  static const _thing = 'tutorial';

  /// Shows the ones that this device hasn't seen yet, in this order. Closing it counts as having seen them all.
  Future<void> show(BuildContext context, List<Vignette> vignettes, {bool hasButtons = false}) async {
    final seen = saved.read(_thing);
    final left = vignettes.where((vignette) => !seen.contains(vignette.name)).toList();
    if (left.isEmpty) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: content.tutorial('skip'),
      barrierColor: sky.withValues(alpha: .8),
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (_, _, _) => _Card(left, tutorial: this, hasButtons: hasButtons),
    );
    _keep(left);
  }

  void _keep(Iterable<Vignette> vignettes) => saved.add(_thing, vignettes.map((vignette) => vignette.name));
}

class _Card extends StatefulWidget {
  const _Card(this.vignettes, {required this.tutorial, required this.hasButtons});

  final List<Vignette> vignettes;
  final Tutorial tutorial;
  final bool hasButtons;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  var _index = 0;

  Vignette get _vignette => widget.vignettes[_index];
  bool get _isLast => _index == widget.vignettes.length - 1;

  String get _text {
    final words = widget.tutorial.content.tutorial;
    return switch (_vignette) {
      .pitch => widget.hasButtons ? words('pitch with buttons') : words('pitch'),
      .add => words('add'),
      .move => words('move'),
      .fill => words('fill'),
      .takeOff => words('take off'),
    };
  }

  void _goOn() {
    if (_isLast) return Navigator.of(context).pop();
    // Kept right away, in case the app is closed halfway.
    widget.tutorial._keep([_vignette]);
    setState(() => _index++);
    SemanticsService.sendAnnouncement(View.of(context), _text, .ltr);
  }

  @override
  Widget build(BuildContext context) {
    final Tutorial(:content, :art) = widget.tutorial;
    final words = content.tutorial;
    final screen = MediaQuery.sizeOf(context);
    final isLow = screen.height < 480 && screen.width > 1.2 * screen.height;
    final count = widget.vignettes.length;

    final demo = VignetteView(
      _vignette,
      key: ValueKey(_vignette),
      content: content,
      art: art,
      hasButtons: widget.hasButtons,
    );
    final talk = Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        Text(
          _text,
          textAlign: .center,
          style: const TextStyle(fontSize: 24, height: 1.08, color: cream),
        ),
        // Goes on in a second line for people who read with large letters.
        Wrap(
          alignment: count == 1 ? .end : .spaceBetween,
          crossAxisAlignment: .center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (count > 1)
              Text(
                words('step', {'number': _index + 1, 'count': count}),
                style: const TextStyle(fontSize: 20, height: 1, color: soft),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!_isLast)
                  SizedBox(
                    height: 48,
                    child: PixelButton(words('skip'), onPressed: () => Navigator.of(context).pop()),
                  ),
                SizedBox(
                  height: 48,
                  child: PixelButton(
                    _isLast ? words('done') : words('next'),
                    colors: goldBox,
                    autofocus: true,
                    onPressed: _goOn,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const .all(14),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isLow ? 760 : 420),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: _text,
              child: Material(
                type: .transparency,
                child: CustomPaint(
                  painter: const PixelBox(noteBox),
                  child: Padding(
                    padding: const .fromLTRB(14, 14, 14, 18),
                    child: isLow
                        ? Row(
                            spacing: 18,
                            children: [
                              Expanded(flex: 6, child: demo),
                              Expanded(flex: 5, child: talk),
                            ],
                          )
                        : Column(mainAxisSize: .min, spacing: 12, children: [demo, talk]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
