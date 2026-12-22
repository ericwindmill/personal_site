import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../theme.dart';

/// A square album cover, or the title set large while there is no image for it.
class Cover extends StatelessComponent {
  const Cover({required this.title, required this.src, this.isNamed = false, super.key});

  final String title;
  final String? src;

  /// Whether the title is already next to the cover, so screen readers can skip this.
  final bool isNamed;

  @override
  Component build(BuildContext context) {
    if (src case final src?) {
      return img(classes: 'cover', src: src, alt: isNamed ? '' : title, width: 1000, height: 1000);
    }
    return span(
      classes: 'cover no-cover',
      attributes: {if (isNamed) 'aria-hidden': 'true'},
      [
        span(classes: 'heavy', [.text(title)]),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.cover').styles(
      raw: {'display': 'block', 'width': '100%', 'height': 'auto', 'aspect-ratio': '1', 'object-fit': 'cover'},
    ),
    css('.no-cover', [
      css('&').styles(
        raw: {
          'container-type': 'inline-size',
          'overflow': 'hidden',
          'background': gray,
          'color': black,
          'text-align': 'left',
        },
      ),
      css('span').styles(
        raw: {'display': 'block', 'padding': '7cqw', 'font-size': '17cqw', 'overflow-wrap': 'break-word'},
      ),
    ]),
  ];
}
