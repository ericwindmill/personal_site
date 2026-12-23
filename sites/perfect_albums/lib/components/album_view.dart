import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';
import 'cover.dart';
import 'star.dart';

/// Everything about a featured album, with its artist's other picks under the cover.
/// It is a page of its own, and one entry in the wall's list.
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
            a(href: album.path, [.text(album.title)]),
          ])
        else
          h1(classes: 'title', [.text(album.title)]),
        p(classes: 'artist heavy', [.text(album.artist)]),
        _facts(album),
        if (album.isPlaceholder)
          p(classes: 'placeholder', [.text('Placeholder: the tier, genres and words here aren’t real yet')]),
        div(classes: 'write-up', [RawText(album.html)]),
        if (album.tracks.isNotEmpty) _tracks(album, 'Standout tracks'),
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
        [Cover(title: other.title, src: other.cover, isNamed: true, isLazy: isInList)],
      ),
      div(
        id: panel,
        classes: 'pick-panel',
        attributes: {'popover': '', 'role': 'dialog', 'aria-label': other.title},
        [
          Cover(title: other.title, src: other.cover, isNamed: true, isLazy: true),
          div([
            h3([.text(other.title)]),
            _facts(other),
            if (other.isPlaceholder) p(classes: 'placeholder', [.text('Placeholder')]),
            div(classes: 'write-up', [RawText(other.html)]),
            if (other.tracks.isNotEmpty) _tracks(other, 'Favorite tracks'),
            // Featured for someone else, so it has a page of its own.
            if (other.isFeatured) a(href: other.path, [.text('Read more')]),
          ]),
          button(
            type: .button,
            classes: 'close',
            attributes: {'popovertarget': panel, 'popovertargetaction': 'hide', 'aria-label': 'Close'},
            const [
              RawText(
                '<svg aria-hidden="true" width="20" height="20" viewBox="0 0 20 20">'
                '<path d="M3 3l14 14M17 3L3 17" stroke="currentColor" stroke-width="4"/></svg>',
              ),
            ],
          ),
        ],
      ),
    ]);
  }

  Component _facts(AlbumEntry album) {
    return ul(classes: 'facts', [
      li([.text('${album.year}')]),
      li([TierName(album.tier)]),
      for (final genre in album.genres) li([.text(genre.label)]),
      if (album.found case final found?) li([.text('Found: $found')]),
    ]);
  }

  Component _tracks(AlbumEntry album, String title) {
    return div(classes: 'tracks', [
      _label(title),
      ul([
        for (final track in album.tracks) li([.text(track)]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.album', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(0, 5fr) minmax(0, 7fr)',
          'align-items': 'start',
          'gap': '40px clamp(28px, 4vw, 64px)',
        },
      ),
      css('.album-cover').styles(raw: {'position': 'sticky', 'top': '28px'}),
      css('h1').styles(raw: {'animation': 'title-in .7s cubic-bezier(.2, .8, .3, 1) backwards'}),
      css('.title a').styles(raw: {'text-decoration': 'none'}),
      css('.title').styles(
        raw: {
          'font-size': 'clamp(50px, 7.6vw, 124px)',
          'line-height': '.92',
          'text-wrap': 'balance',
          'overflow-wrap': 'break-word',
        },
      ),
      css('.artist').styles(raw: {'margin-top': '.4em', 'font-size': 'clamp(30px, 4.2vw, 64px)'}),
      css('article > .facts').styles(raw: {'margin-top': '28px'}),
      css('article > .write-up').styles(raw: {'margin-top': '28px', 'font-size': 'clamp(20px, 1.8vw, 25px)'}),
      css('.label').styles(
        raw: {'margin': '40px 0 10px', 'font-size': '22px', 'font-weight': '900', 'letter-spacing': '-.03em'},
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
    css('.facts', [
      css('&').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'font-weight': '500'}),
      css('li:not(:last-child)::after').styles(raw: {'content': '"-" / ""', 'margin': '0 .4em'}),
    ]),
    css('.write-up', [
      css('&').styles(raw: {'max-width': '34em'}),
      css('p + p').styles(raw: {'margin-top': '1em'}),
    ]),
    css('.placeholder').styles(
      raw: {
        'display': 'inline-block',
        'margin-top': '20px',
        'padding': '4px 12px',
        'border': '1px dashed $dim',
        'color': gray,
        'font-size': '16px',
      },
    ),
    css('.pick', [
      css('&').styles(raw: {'display': 'block', 'width': '100%'}),
      css('.cover').styles(
        raw: {'filter': 'grayscale(1) brightness(.5)', 'transition': 'filter .25s'},
      ),
      css('&:hover .cover, &:focus-visible .cover').styles(raw: {'filter': 'grayscale(0) brightness(1)'}),
    ]),
    css('.pick-panel', [
      css('&').styles(
        raw: {
          'width': 'min(640px, calc(100vw - 32px))',
          'max-height': 'calc(100dvh - 32px)',
          'padding': '24px',
          'border': '2px solid $white',
          'background': black,
          'color': white,
        },
      ),
      css('&:popover-open').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': '200px minmax(0, 1fr)',
          'align-items': 'start',
          'gap': '20px 24px',
          'animation': 'panel-in .3s cubic-bezier(.2, .8, .3, 1)',
        },
      ),
      css('&::backdrop').styles(raw: {'background': 'rgb(0 0 0 / .7)'}),
      css('h3').styles(raw: {'padding-right': '44px', 'font-size': '34px'}),
      css('.facts').styles(raw: {'margin': '12px 0', 'font-size': '17px'}),
      css('.placeholder').styles(raw: {'margin': '0 0 12px'}),
      css('.label').styles(raw: {'margin': '18px 0 4px', 'font-size': '18px'}),
      css('.close').styles(
        raw: {
          'position': 'absolute',
          'top': '10px',
          'right': '10px',
          'display': 'grid',
          'place-items': 'center',
          'width': '44px',
          'height': '44px',
        },
      ),
      css.media(narrow, [
        css('&:popover-open').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)'}),
        css('& > .cover').styles(raw: {'width': '140px'}),
      ]),
    ]),
    css.keyframes('title-in', {
      'from': const Styles(raw: {'font-weight': '100'}),
    }),
    css.keyframes('panel-in', {
      'from': const Styles(raw: {'opacity': '0', 'transform': 'translateY(16px)'}),
    }),
  ];
}
