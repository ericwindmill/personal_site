import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'swell.dart';

/// Switches between the two ways in: the reviews and the wall.
class ViewNav extends StatelessComponent {
  const ViewNav({required this.path, super.key});

  /// The page this is on.
  final String path;

  @override
  Component build(BuildContext context) {
    return nav(
      classes: 'view-nav gutter',
      attributes: {'aria-label': 'Views'},
      [
        for (final (label, href) in [('Perfect albums', '/'), ('All albums', '/wall')])
          SwellLink(label, href: href, isCurrent: href == path),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.view-nav').styles(
      raw: {
        'display': 'flex',
        'justify-content': 'center',
        'gap': '.9em',
        'padding-top': 'clamp(16px, 2.4vw, 32px)',
        'font-size': 'clamp(22px, 3vw, 44px)',
        'line-height': '1.3',
        'letter-spacing': '-.035em',
        'white-space': 'nowrap',
      },
    ),
  ];
}
