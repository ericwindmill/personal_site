import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';

class NotFoundPage extends StatelessComponent {
  const NotFoundPage({super.key});

  @override
  Component build(BuildContext context) {
    return .fragment([
      const Banner(title: 'Nothing here but wind'),
      main_(classes: 'writing-page gutter', [
        p([.text('That page doesn’t exist, or it moved.')]),
        a(classes: 'arrow-link', href: '/', [.text('Go to the home page')]),
      ]),
      const SiteFooter(),
    ]);
  }
}
