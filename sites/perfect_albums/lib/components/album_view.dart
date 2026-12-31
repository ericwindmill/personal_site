import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';
import 'album_facts.dart';
import 'album_panel.dart';
import 'cover.dart';

/// Everything about an album, with its artist's other picks under the cover if it has any.
/// It is a perfect album's own page, and one entry on the home page and in the wall's list.
class AlbumView extends StatelessComponent {
  const AlbumView(this.album, {this.isInList = false, super.key});

  final AlbumEntry album;
  final bool isInList;

  @override
  Component build(BuildContext context) {
    return div(classes: 'album', [
      div(classes: 'album-cover', [
        div(styles: Styles(raw: {'view-transition-name': 'cover-${album.slug}'}), [
          Cover(title: album.title, src: album.cover, isLazy: isInList),
        ]),
        for (final group in album.others)
          section([
            _label('Also by ${group.artist}'),
            ul([for (final other in group.albums) _pick(other)]),
          ]),
      ]),
      article([
        if (isInList)
          h2(classes: 'title', [
            if (album.isPerfect) a(href: album.path, [.text(album.title)]) else .text(album.title),
          ])
        else
          h1(classes: 'title', [.text(album.title)]),
        p(classes: 'artist medium', [.text('${album.artist}, ${album.year}')]),
        AlbumFacts(album),
        if (album.isPlaceholder) const PlaceholderNote(),
        AlbumWriteUp(album),
        if (album.tracks.isNotEmpty) TrackList(album.tracks, label: _label('Standout tracks')),
        if (album.links.isNotEmpty)
          div(classes: 'listen', [
            _label('Listen'),
            ul([
              for (final MapEntry(key: name, value: url) in album.links.entries)
                li([
                  a(href: url, [.text(name)]),
                ]),
            ]),
          ]),
        WrittenOn(album),
      ]),
    ]);
  }

  Component _label(String text) => isInList ? h3(classes: 'label', [.text(text)]) : h2(classes: 'label', [.text(text)]);

  /// A small gray cover that opens a panel about the album. The browser does the opening and closing.
  Component _pick(AlbumEntry other) {
    // A collaboration can be a side pick in two places.
    final panel = 'pick-${album.slug}-${other.slug}';
    return li([
      button(
        type: .button,
        classes: 'pick',
        attributes: {'popovertarget': panel, 'aria-label': 'About ${other.title}'},
        [Cover(title: other.title, src: other.smallCover ?? other.cover, isNamed: true, isLazy: isInList)],
      ),
      AlbumPanel(other, id: panel),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.album', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(0, 3fr) minmax(0, 7fr)',
          'align-items': 'start',
          'gap': '40px clamp(28px, 4vw, 64px)',
          'max-width': contentWidth,
          'margin': '0 auto',
        },
      ),
      css('.album-cover').styles(raw: {'position': 'sticky', 'top': '28px'}),
      css('h1').styles(raw: {'animation': 'title-in .7s cubic-bezier(.2, .8, .3, 1) backwards'}),
      css('.title a').styles(raw: {'text-decoration': 'none'}),
      css('.title').styles(
        raw: {
          'font-size': 'clamp(48px, 6.6vw, 96px)',
          'line-height': '.92',
          'text-wrap': 'balance',
          'overflow-wrap': 'break-word',
        },
      ),
      css('article > .written').styles(raw: {'margin-top': '32px'}),
      css('.artist').styles(raw: {'margin-top': '.4em', 'font-size': 'clamp(26px, 3vw, 44px)'}),
      css('article > .facts').styles(raw: {'margin-top': '14px'}),
      css('article > .write-up').styles(raw: {'margin-top': '28px', 'font-size': 'clamp(18px, 1.5vw, 16pt)'}),
      css('.label').styles(
        raw: {'margin': '40px 0 10px', 'font-size': '22px', 'letter-spacing': '-.03em'},
      ),
      css('.album-cover .label').styles(raw: {'margin-top': '28px'}),
      css('.album-cover section > ul').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '12px'}),
      css('.album-cover section > ul > li').styles(raw: {'width': 'clamp(76px, 8vw, 112px)'}),
      css('.listen ul').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '0 24px'}),
      css('.listen a').styles(raw: {'display': 'inline-block', 'padding': '8px 0'}),
      css.media(narrow, [
        css('&').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)', 'gap': '32px'}),
        // The cover, then the words, then the other picks.
        css('.album-cover').styles(raw: {'display': 'contents'}),
        css('.album-cover section').styles(raw: {'order': '1'}),
        css('.album-cover .label').styles(raw: {'margin-top': '0'}),
      ]),
    ]),
    css('.album-page').styles(raw: {'padding-top': 'clamp(20px, 3vw, 44px)'}),
    css('.pick', [
      css('&').styles(raw: {'display': 'block', 'width': '100%'}),
      css('.cover').styles(
        raw: {'filter': 'grayscale(1) brightness(.5)', 'transition': 'filter .25s'},
      ),
      css('&:hover .cover, &:focus-visible .cover').styles(raw: {'filter': 'grayscale(0) brightness(1)'}),
    ]),
    css.keyframes('title-in', {
      'from': const Styles(raw: {'font-weight': '100'}),
    }),
  ];
}
