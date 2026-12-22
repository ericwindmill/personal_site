import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';

class NotFoundPage extends StatelessComponent {
  const NotFoundPage({required this.paths, super.key});

  /// Where "Play me something" can land.
  final List<String> paths;

  @override
  Component build(BuildContext context) {
    return .fragment([
      SiteHeader(otherPaths: paths),
      main_(classes: 'not-found gutter', [
        h1([.text('Not on the list.')]),
        p([
          .text('There is no album here. '),
          a(href: '/', [.text('See the ones there are')]),
        ]),
      ]),
      const SiteFooter(),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.not-found', [
      css('&').styles(raw: {'padding-top': 'clamp(48px, 9vw, 128px)'}),
      css('h1').styles(raw: {'margin-bottom': '24px', 'font-size': 'clamp(56px, 11vw, 170px)'}),
    ]),
  ];
}
