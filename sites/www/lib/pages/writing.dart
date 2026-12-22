import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../components/writing_list.dart';
import '../content/site.dart';
import '../content/writing_item.dart';

class WritingPage extends StatelessComponent {
  const WritingPage({required this.writing, super.key});

  final List<WritingItem> writing;

  @override
  Component build(BuildContext context) {
    return .fragment([
      const Banner(title: writingTitle, current: '/writing'),
      main_(classes: 'writing-page gutter', [WritingList(items: writing)]),
      const SiteFooter(),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.writing-page').styles(
      raw: {'padding-top': 'clamp(28px, 4vw, 52px)', 'padding-bottom': 'clamp(64px, 9vw, 128px)'},
    ),
  ];
}
