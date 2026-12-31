import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../content/site.dart';
import '../theme.dart';
import 'icons.dart';

/// Goes straight back to the home page or the wall, the way it was last filtered and sorted, however many albums ago
/// that was.
@client
class BackLink extends StatefulComponent {
  const BackLink({super.key});

  static const _key = 'wall';

  /// Notes the address to go back to, for as long as this tab is open.
  static void remember(String path) => web.window.sessionStorage.setItem(_key, path);

  @override
  State<BackLink> createState() => _BackLinkState();

  @css
  static List<StyleRule> get styles => [
    css('.back', [
      css('&').styles(raw: {'display': 'flex', 'align-items': 'center', 'gap': '14px', 'text-decoration': 'none'}),
      css('.heavy').styles(raw: {'font-size': '26px'}),
      css('&:hover .icon').styles(raw: {'transform': 'translateX(-4px)'}),
      css.media(narrow, [
        css('.heavy').styles(raw: {'font-size': '22px'}),
      ]),
    ]),
  ];
}

class _BackLinkState extends State<BackLink> {
  String _path = '/';

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    // The first build has to match the pre-rendered page.
    context.binding.addPostFrameCallback(() {
      final path = web.window.sessionStorage.getItem(BackLink._key);
      if (path != null) setState(() => _path = path);
    });
  }

  @override
  Component build(BuildContext context) {
    return a(
      classes: 'back',
      href: _path,
      attributes: {'aria-label': 'Back to $siteName', 'title': 'All albums'},
      const [
        span(classes: 'round', [Icons.back]),
        span(classes: 'heavy', [.text(siteName)]),
      ],
    );
  }
}
