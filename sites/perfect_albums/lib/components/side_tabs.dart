import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../theme.dart';
import 'icons.dart';
import 'roast.dart';

/// Two buttons that stick out from the left edge of the page and stay on screen: roast and shuffle.
class SideTabs extends StatelessComponent {
  const SideTabs({required this.onShuffle, super.key});

  final VoidCallback onShuffle;

  @override
  Component build(BuildContext context) {
    return div(classes: 'side-tabs', [
      const Roast(),
      button(
        type: .button,
        classes: 'side-tab',
        attributes: {'aria-label': 'Random album', 'title': 'Random album'},
        onClick: onShuffle,
        const [Icons.shuffle],
      ),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.side-tabs', [
      // They start level with the line above the filters, then stop partway up the screen.
      css('&').styles(
        raw: {
          'position': 'sticky',
          'top': 'min(40dvh, 30vw)',
          'z-index': '2',
          'display': 'grid',
          'gap': '6px',
          'width': 'max-content',
          'height': '102px',
          'margin': '-51px 0',
          // Keeps them above the covers while those glide around.
          'view-transition-name': 'side-tabs',
        },
      ),
      css.media(narrow, [
        css('&').styles(raw: {'position': 'fixed', 'inset': 'auto auto 20px 0', 'margin': '0'}),
      ]),
    ]),
    css('.side-tab', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'place-items': 'center',
          'width': '44px',
          'height': '48px',
          'padding-right': '4px',
          'border-radius': '0 24px 24px 0',
          'background': white,
          'color': black,
          'transition': 'width .25s cubic-bezier(.2, .8, .3, 1)',
        },
      ),
      css('&:hover, &:focus-visible').styles(raw: {'width': '54px'}),
      css('.icon').styles(raw: {'width': '22px', 'height': '22px'}),
      // White on white would vanish.
      css('&:focus-visible').styles(raw: {'outline': '3px solid $black', 'outline-offset': '-6px'}),
    ]),
  ];
}
