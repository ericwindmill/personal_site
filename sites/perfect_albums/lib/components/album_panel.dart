import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';
import 'album_facts.dart';
import 'cover.dart';
import 'panel.dart';

/// Everything about an album in a box that opens over the page, for the ones without a page of their own.
class AlbumPanel extends StatelessComponent {
  const AlbumPanel(this.album, {required this.id, super.key});

  final AlbumEntry album;
  final String id;

  @override
  Component build(BuildContext context) {
    return Panel(
      id: id,
      label: album.title,
      classes: 'album-panel',
      [
        Cover(title: album.title, src: album.smallCover ?? album.cover, isNamed: true, isLazy: true),
        div([
          h3(classes: 'heavy', [.text(album.title)]),
          p(classes: 'by', [.text(album.artist)]),
          AlbumFacts(album),
          if (album.isPlaceholder) const PlaceholderNote(),
          if (album.html.isNotEmpty) div(classes: 'write-up', [RawText(album.html)]),
          if (album.tracks.isNotEmpty) TrackList(album.tracks, label: h4(classes: 'label', [.text('Favorite tracks')])),
          if (album.isPerfect) a(href: album.path, [.text('Read more')]),
          WrittenOn(album),
        ]),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.album-panel', [
      css('&:popover-open').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': '200px minmax(0, 1fr)',
          'align-items': 'start',
          'gap': '20px 24px',
        },
      ),
      css('h3').styles(raw: {'padding-right': '44px', 'font-size': '34px'}),
      css('.by').styles(raw: {'margin-top': '8px', 'line-height': '1.2'}),
      css('.facts').styles(raw: {'margin': '12px 0', 'font-size': '17px'}),
      css('.placeholder').styles(raw: {'margin': '0 0 12px'}),
      css('.label').styles(raw: {'margin': '18px 0 4px', 'font-size': '18px'}),
      css('.written').styles(raw: {'margin-top': '18px'}),
      css.media(narrow, [
        css('&:popover-open').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)'}),
        css('& > .cover').styles(raw: {'width': '140px'}),
      ]),
    ]),
  ];
}
