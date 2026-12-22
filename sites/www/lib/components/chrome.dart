import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/site.dart';
import '../theme.dart';
import 'windmill.dart';

/// The links across the top of every page. Inner pages also get the site's name.
class SiteNav extends StatelessComponent {
  const SiteNav({this.home = false, this.current, super.key});

  final bool home;
  final String? current;

  @override
  Component build(BuildContext context) {
    return header(classes: 'site-header gutter', [
      nav(
        attributes: {'aria-label': 'Main'},
        [
          if (!home) a(classes: 'site-name', href: '/', [.text(siteName)]),
          for (final (label, href) in [
            ('Work', '/#work'),
            ('Writing', home ? '/#writing' : '/writing'),
            ('Projects', '/#projects'),
          ])
            a(href: href, attributes: {if (href == current) 'aria-current': 'page'}, [.text(label)]),
        ],
      ),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-header', [
      css('&').styles(raw: {'position': 'relative', 'z-index': '1', 'padding-top': '12px', 'font': '17px/1.6 $sans'}),
      css('nav').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '0 clamp(15px, 2.2vw, 28px)'}),
      css('a').styles(
        raw: {'display': 'inline-flex', 'align-items': 'center', 'min-height': '44px', 'text-decoration': 'none'},
      ),
      css('a:hover, .site-header a[aria-current]').styles(raw: {'text-decoration': 'underline'}),
      css('.site-name').styles(raw: {'margin-right': 'auto', 'font-weight': '600'}),
    ]),
  ];
}

/// The pink banner at the top of inner pages.
class Banner extends StatelessComponent {
  const Banner({required this.title, this.subtitle, this.current, super.key});

  final String title;
  final String? subtitle;
  final String? current;

  @override
  Component build(BuildContext context) {
    return div(classes: 'banner', [
      SiteNav(current: current),
      div(classes: 'banner-body gutter', [
        div(classes: 'banner-text', [
          h1([.text(title)]),
          if (subtitle case final subtitle?) p([.text(subtitle)]),
        ]),
        div(classes: 'banner-mill', [const SmallWindmill()]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.banner', [
      css('&').styles(raw: {'overflow': 'hidden', 'background': sky, 'border-bottom': '14px solid $navy'}),
      css('.banner-body').styles(
        raw: {'display': 'flex', 'align-items': 'flex-end', 'justify-content': 'space-between', 'gap': '24px'},
      ),
      css('.banner-text').styles(raw: {'flex': '1', 'padding': 'clamp(28px, 5vw, 64px) 0 clamp(28px, 4vw, 48px)'}),
      css('h1').styles(
        raw: {
          'font-size': 'clamp(42px, 6.5vw, 92px)',
          'line-height': '1',
          'letter-spacing': '-.025em',
          'text-wrap': 'balance',
          'overflow-wrap': 'break-word',
        },
      ),
      css('p').styles(raw: {'margin-top': '18px', 'font': '17px/1.6 $sans'}),
      css('.banner-mill').styles(
        raw: {'flex': 'none', 'width': 'clamp(92px, 17vw, 220px)', 'aspect-ratio': '164 / 200'},
      ),
      css('svg').styles(raw: {'display': 'block', 'width': '100%', 'height': '100%', 'overflow': 'visible'}),
    ]),
  ];
}

class SiteFooter extends StatelessComponent {
  const SiteFooter({super.key});

  @override
  Component build(BuildContext context) {
    return footer(classes: 'site-footer', [
      const TulipRow(),
      div(classes: 'gutter', [
        a(href: githubUrl, [.text('GitHub')]),
        a(href: '/feed.xml', [.text('RSS')]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-footer', [
      css('&').styles(raw: {'background': navy, 'color': '#fff'}),
      css('div').styles(
        raw: {
          'display': 'flex',
          'gap': '28px',
          'padding-top': '14px',
          'padding-bottom': '26px',
          'font': '17px/1.6 $sans',
        },
      ),
      css('a').styles(raw: {'display': 'inline-flex', 'align-items': 'center', 'min-height': '44px'}),
    ]),
  ];
}
