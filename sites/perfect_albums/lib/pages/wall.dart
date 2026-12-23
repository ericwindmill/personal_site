import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/chrome.dart';
import '../components/wall.dart';
import '../components/wordmark.dart';
import '../content/album.dart';
import '../content/site.dart';

class WallPage extends StatelessComponent {
  const WallPage(this.albums, {super.key});

  final List<AlbumEntry> albums;

  @override
  Component build(BuildContext context) {
    return .fragment([
      main_([
        const Wordmark(),
        Wall(albums: albums),
        section(
          classes: 'about gutter',
          attributes: {'aria-labelledby': 'about'},
          [
            h2(id: 'about', [.text('What is this?')]),
            div([
              for (final paragraph in about) p([.text(paragraph)]),
            ]),
          ],
        ),
      ]),
      const SiteFooter(),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.about', [
      css('&').styles(raw: {'padding-top': 'clamp(88px, 11vw, 160px)'}),
      css('h2').styles(raw: {'font-size': 'clamp(40px, 6vw, 88px)', 'margin-bottom': '28px'}),
      css('div').styles(raw: {'display': 'grid', 'gap': '18px', 'max-width': '32em', 'font-size': '23px'}),
    ]),
  ];
}
