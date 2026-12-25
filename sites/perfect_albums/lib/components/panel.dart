import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../theme.dart';

/// A box that opens over the page, from any button whose `popovertarget` is [id].
/// The browser does the opening and closing.
class Panel extends StatelessComponent {
  const Panel(this.children, {required this.id, required this.label, this.classes = '', super.key});

  final List<Component> children;
  final String id;
  final String label;
  final String classes;

  @override
  Component build(BuildContext context) {
    return div(
      id: id,
      classes: 'panel $classes',
      attributes: {'popover': '', 'role': 'dialog', 'aria-label': label},
      [
        ...children,
        button(
          type: .button,
          classes: 'close',
          attributes: {'popovertarget': id, 'popovertargetaction': 'hide', 'aria-label': 'Close'},
          const [
            RawText(
              '<svg aria-hidden="true" width="20" height="20" viewBox="0 0 20 20">'
              '<path d="M3 3l14 14M17 3L3 17" stroke="currentColor" stroke-width="4"/></svg>',
            ),
          ],
        ),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.panel', [
      css('&').styles(
        raw: {
          'width': 'min(640px, calc(100vw - 32px))',
          'max-height': 'calc(100dvh - 32px)',
          'padding': '24px',
          'border': '2px solid $white',
          'background': black,
          'color': white,
        },
      ),
      css('&:popover-open').styles(raw: {'animation': 'panel-in .3s cubic-bezier(.2, .8, .3, 1)'}),
      css('&::backdrop').styles(raw: {'background': 'rgb(0 0 0 / .7)'}),
      css('.close').styles(
        raw: {
          'position': 'absolute',
          'top': '10px',
          'right': '10px',
          'display': 'grid',
          'place-items': 'center',
          'width': '44px',
          'height': '44px',
        },
      ),
    ]),
    css.keyframes('panel-in', {
      'from': const Styles(raw: {'opacity': '0', 'transform': 'translateY(16px)'}),
    }),
  ];
}
