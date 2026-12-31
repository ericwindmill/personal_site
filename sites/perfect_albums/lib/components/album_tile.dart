import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';
import 'cover.dart';
import 'star.dart';

/// A cover in a `.wall`, with its name on hover. It either follows [href] or opens the panel with the id [panel].
class AlbumTile extends StatelessComponent {
  const AlbumTile(this.album, {this.href, this.panel, this.isLit = false, this.hasTier = true, super.key})
    : assert((href == null) != (panel == null));

  final AlbumEntry album;
  final String? href;
  final String? panel;

  /// Whether to look hovered, while a random album is being picked.
  final bool isLit;

  /// Whether to point out that it's perfect.
  final bool hasTier;

  @override
  Component build(BuildContext context) {
    final classes = isLit ? 'tile lit' : 'tile';
    final face = [
      Cover(title: album.title, src: album.smallCover ?? album.cover, isNamed: true, isLazy: true),
      span(classes: 'caption', [
        span(classes: 'heavy', [.text(album.title)]),
        span([.text(album.artist)]),
        if (hasTier && album.isPerfect) TierName(album.tier),
      ]),
    ];
    if (href case final href?) return a(classes: classes, href: href, face);
    return button(type: .button, classes: classes, attributes: {'popovertarget': panel!}, face);
  }

  @css
  static List<StyleRule> get styles => [
    css('.wall', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'repeat(auto-fill, minmax(clamp(150px, 17vw, 240px), 1fr))',
          'gap': '12px',
        },
      ),
      css('.tile').styles(
        raw: {
          'position': 'relative',
          'display': 'block',
          'width': '100%',
          'overflow': 'hidden',
          'text-align': 'left',
          'text-decoration': 'none',
        },
      ),
      css('.tile:focus-visible').styles(raw: {'outline-offset': '3px'}),
      css('.tile .cover').styles(raw: {'transition': 'opacity .12s'}),
      css('&.picking .tile:not(.lit) .cover').styles(raw: {'opacity': '.18'}),
      css('.caption').styles(
        raw: {
          'position': 'absolute',
          'inset': 'auto 0 0',
          'display': 'grid',
          'gap': '4px',
          'padding': '12px 14px 14px',
          'background': black,
          'font-size': '16px',
          'line-height': '1.25',
          'transform': 'translateY(101%)',
          'transition': 'transform .28s cubic-bezier(.2, .8, .3, 1)',
        },
      ),
      css('.caption .heavy').styles(
        raw: {'font-size': '22px', 'line-height': '1', 'font-weight': '200', 'transition': 'font-weight .45s'},
      ),
      css('.tile:hover .caption, .tile:focus-visible .caption, .tile.lit .caption').styles(raw: {'transform': 'none'}),
      css('.tile:hover .heavy, .tile:focus-visible .heavy, .tile.lit .heavy').styles(raw: {'font-weight': '900'}),
      css.media(touch, [
        css('&').styles(raw: {'row-gap': '22px'}),
        css('.caption').styles(raw: {'position': 'static', 'padding': '10px 0 0', 'transform': 'none'}),
        css('.caption .heavy').styles(raw: {'font-size': '19px', 'font-weight': '900'}),
      ]),
    ]),
  ];
}
