import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/site.dart';
import '../theme.dart';
import 'random_link.dart';
import 'swell.dart';

/// The top of every page but the wall.
class SiteHeader extends StatelessComponent {
  const SiteHeader({required this.otherPaths, super.key});

  /// Where "Play me something" can land.
  final List<String> otherPaths;

  @override
  Component build(BuildContext context) {
    return header(classes: 'site-header gutter', [
      a(classes: 'heavy', href: '/', [.text(siteName)]),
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
      css('a').styles(raw: {'font-size': '26px', 'text-decoration': 'none'}),
      css('a, button').styles(
        raw: {'justify-items': 'end', 'display': 'inline-grid', 'align-content': 'center', 'min-height': '44px'},
      ),
      css.media(narrow, [
        css('&').styles(raw: {'flex-wrap': 'nowrap', 'gap': '12px', 'padding-top': '12px'}),
        css('a').styles(raw: {'font-size': '22px'}),
        css('button').styles(raw: {'font-size': '17px', 'white-space': 'nowrap'}),
        css('button::after').styles(raw: {'content': 'none'}),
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
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-footer').styles(raw: {'padding-top': 'clamp(72px, 9vw, 128px)', 'padding-bottom': '36px'}),
  ];
}
