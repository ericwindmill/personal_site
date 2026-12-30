import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/site.dart';
import '../theme.dart';
import 'back_link.dart';
import 'random_link.dart';
import 'swell.dart';

/// The top of every page but the home page and the wall.
class SiteHeader extends StatelessComponent {
  const SiteHeader({required this.otherPaths, super.key});

  /// Where the shuffle button can land.
  final List<String> otherPaths;

  @override
  Component build(BuildContext context) {
    return header(classes: 'site-header gutter', [
      const BackLink(),
      RandomLink(paths: otherPaths),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-header', [
      css('&').styles(
        raw: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          'align-items': 'center',
          'justify-content': 'space-between',
          'gap': '0 24px',
          'padding-top': '20px',
        },
      ),
      css.media(narrow, [
        css('&').styles(raw: {'flex-wrap': 'nowrap', 'gap': '12px', 'padding-top': '12px'}),
      ]),
    ]),
  ];
}

class SiteFooter extends StatelessComponent {
  const SiteFooter({super.key});

  @override
  Component build(BuildContext context) {
    return footer(classes: 'site-footer gutter', [
      SwellLink('ericwindmill.com', href: homeUrl),
      SwellLink('RSS', href: '/feed.xml'),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-footer').styles(
      raw: {'display': 'flex', 'gap': '28px', 'padding-top': 'clamp(72px, 9vw, 128px)', 'padding-bottom': '36px'},
    ),
  ];
}
