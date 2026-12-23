import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../content/album.dart';
import '../content/wall_filter.dart';
import '../theme.dart';
import 'album_view.dart';
import 'cover.dart';
import 'scrubber.dart';
import 'star.dart';
import 'swell.dart';
import 'tier_venn.dart';

/// Every featured album, with the controls that sort and filter them.
///
/// Pre-rendered with everything showing, so it reads fine without JavaScript.
@client
class Wall extends StatefulComponent {
  const Wall({required this.albums, super.key});

  final List<AlbumEntry> albums;

  @override
  State<Wall> createState() => _WallState();

  @css
  static List<StyleRule> get styles => [
    css('.genres', [
      css('&').styles(
        raw: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          'justify-content': 'center',
          'gap': '0 .26em',
          'padding-top': 'clamp(28px, 4vw, 56px)',
          'padding-bottom': 'clamp(32px, 5vw, 72px)',
          'font-size': 'min(4.6vw, 76px)',
          'line-height': '1.2',
        },
      ),
      css('li').styles(raw: {'display': 'flex', 'gap': '.26em'}),
      css('li:not(:last-child)::after').styles(raw: {'content': '"-" / ""', 'font-weight': '900'}),
      css('.row').styles(raw: {'flex-basis': '100%'}),
      css('.row::after, .row.small, .ends-wide::after').styles(raw: {'display': 'none'}),
      css('.swell').styles(raw: {'justify-items': 'center'}),
      css.media(narrow, [
        css('&').styles(raw: {'font-size': '8.4vw'}),
        css('.row.small, .ends-wide::after').styles(raw: {'display': 'block'}),
        css('.row.wide, .ends-small::after').styles(raw: {'display': 'none'}),
      ]),
      css('.swell > span').styles(raw: {'font-weight': '900', 'transition': 'font-weight .25s, color .25s'}),
      css('&.some .swell:not([aria-pressed=true]):not(:hover) > span').styles(
        raw: {'font-weight': '200', 'color': dim},
      ),
    ]),
    css('.wall-layout', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(260px, 372px) minmax(0, 1fr)',
          'align-items': 'start',
          'gap': '32px clamp(28px, 4vw, 64px)',
        },
      ),
      css('.controls').styles(raw: {'position': 'sticky', 'top': '28px', 'display': 'grid', 'gap': '26px'}),
      css('.sorts').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '4px 22px'}),
      css('.sorts button').styles(raw: {'min-height': '32px', 'align-items': 'center'}),
      css.media(narrow, [
        css('&').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)'}),
        css('.controls').styles(raw: {'position': 'static'}),
        css('.venn').styles(raw: {'max-width': '372px', 'margin': '0 auto'}),
        css('.sorts').styles(raw: {'gap': '0 18px', 'font-size': '17px'}),
        css('.sorts button').styles(raw: {'min-height': '44px'}),
      ]),
    ]),
    // The list needs the whole width, so its controls sit above it in a band.
    css('.wall-layout.as-list', [
      css('&').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)', 'gap': '32px'}),
      css('.controls').styles(
        raw: {
          'position': 'static',
          'grid-template-columns': 'minmax(260px, 372px) minmax(0, 1fr)',
          'align-content': 'center',
          'gap': '20px clamp(28px, 5vw, 80px)',
          'padding-bottom': '16px',
        },
      ),
      css('.venn').styles(raw: {'grid-row': '1 / span 3'}),
      css.media(narrow, [
        css('.controls').styles(raw: {'grid-template-columns': 'minmax(0, 1fr)', 'gap': '26px'}),
        css('.venn').styles(raw: {'grid-row': 'auto'}),
      ]),
    ]),
    css('.list-layout', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(0, 1fr) 64px',
          'align-items': 'start',
          // The strip goes all the way to the edge, where thumbs are.
          'margin-right': 'calc(-1 * $gutter)',
        },
      ),
      css('.list > li').styles(
        raw: {
          'padding': 'clamp(36px, 5vw, 72px) clamp(8px, 2vw, 32px) clamp(64px, 9vw, 128px) 0',
          'border-top': '1px solid $white',
          'scroll-margin-top': '-1px',
        },
      ),
      css.media(narrow, [
        css('&').styles(raw: {'grid-template-columns': 'minmax(0, 1fr) 48px'}),
      ]),
    ]),
    css('.toolbar').styles(
      raw: {
        'grid-column': '1 / -1',
        'display': 'flex',
        'justify-content': 'space-between',
        'align-items': 'baseline',
        'font-size': '22px',
      },
    ),
    css('.layouts', [
      css('&').styles(raw: {'display': 'flex', 'gap': '18px'}),
      css('button').styles(raw: {'min-height': '32px', 'align-items': 'center'}),
      css.media(narrow, [
        css('button').styles(raw: {'min-height': '44px'}),
      ]),
    ]),
    css('.years', [
      css('&').styles(raw: {'display': 'flex', 'align-items': 'baseline', 'gap': '.3em', 'font-size': '34px'}),
      css('label').styles(raw: {'display': 'contents'}),
      css('input').styles(
        raw: {
          'width': '2.6em',
          'border-bottom': '2px solid $white',
          'font-weight': '900',
          'letter-spacing': '-.035em',
          'text-align': 'center',
        },
      ),
      css('input::placeholder').styles(raw: {'color': white, 'opacity': '1', 'font-weight': '200'}),
    ]),
    css('.tally').styles(raw: {'display': 'flex', 'gap': '16px', 'align-items': 'baseline', 'min-height': '30px'}),
    css('.play', [
      css('&').styles(
        raw: {
          'justify-self': 'start',
          'min-height': '56px',
          'padding': '0 28px',
          'border-radius': '28px',
          'background': white,
          'color': black,
          'font-size': '22px',
          'font-weight': '900',
          'letter-spacing': '-.03em',
          'transition': 'letter-spacing .25s, padding .25s',
        },
      ),
      css('&:hover').styles(raw: {'letter-spacing': '.01em', 'padding': '0 24px'}),
    ]),
    css('.wall', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'repeat(auto-fill, minmax(clamp(150px, 17vw, 240px), 1fr))',
          'gap': '12px',
        },
      ),
      css('a')
          .styles(raw: {'position': 'relative', 'display': 'block', 'overflow': 'hidden', 'text-decoration': 'none'}),
      css('a:focus-visible').styles(raw: {'outline-offset': '3px'}),
      css('.cover').styles(raw: {'transition': 'opacity .12s'}),
      css('&.picking a:not(.lit) .cover').styles(raw: {'opacity': '.18'}),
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
      css('a:hover .caption, a:focus-visible .caption, a.lit .caption').styles(raw: {'transform': 'none'}),
      css('a:hover .heavy, a:focus-visible .heavy, a.lit .heavy').styles(raw: {'font-weight': '900'}),
      css.media(touch, [
        css('&').styles(raw: {'row-gap': '22px'}),
        css('.caption').styles(raw: {'position': 'static', 'padding': '10px 0 0', 'transform': 'none'}),
        css('.caption .heavy').styles(raw: {'font-size': '19px', 'font-weight': '900'}),
      ]),
    ]),
    css('.nothing').styles(raw: {'font-size': 'clamp(34px, 5vw, 72px)'}),
  ];
}

class _WallState extends State<Wall> with ViewTransitionMixin {
  WallFilter _filter = const WallFilter();

  // What is typed in the year boxes, which may not be a whole year yet.
  String _from = '';
  String _to = '';

  /// The album lit up while a random one is being picked.
  AlbumEntry? _lit;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    // The first build has to match the pre-rendered page, so read the address right after it.
    context.binding.addPostFrameCallback(() {
      final filter = WallFilter.fromQuery(Uri.parse(web.window.location.href).queryParameters);
      if (filter.toPath() == '/') return;
      setState(() {
        _filter = filter;
        _from = '${filter.from ?? ''}';
        _to = '${filter.to ?? ''}';
      });
    });
  }

  void _show(WallFilter filter) {
    if (filter.toPath() == _filter.toPath()) return;
    web.window.history.replaceState(null, '', filter.toPath());
    setStateWithViewTransition(() => _filter = filter);
  }

  void _typeYears({String? from, String? to}) {
    setState(() {
      _from = from ?? _from;
      _to = to ?? _to;
    });
    _show(_filter.withYears(WallFilter.parseYear(_from), WallFilter.parseYear(_to)));
  }

  void _reset() {
    setState(() => _from = _to = '');
    _show(_filter.cleared());
  }

  /// Flicks around the wall, slower and slower, then opens where it stops.
  Future<void> _playSomething() async {
    if (_lit != null) return;
    final shown = _filter.apply(component.albums);
    final pool = shown.isEmpty ? component.albums : shown;
    final random = Random();
    final pick = pool[random.nextInt(pool.length)];
    final isCalm = web.window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (_filter.layout == .list && shown.isNotEmpty) {
      web.document
          .getElementById(pick.slug)
          ?.scrollIntoView(web.ScrollIntoViewOptions(behavior: isCalm ? 'auto' : 'smooth'));
      return;
    }
    if (!isCalm && shown.length > 1) {
      for (var i = 0; i < 9; i++) {
        final others = [
          for (final album in pool)
            if (album != _lit) album,
        ];
        setState(() => _lit = others[random.nextInt(others.length)]);
        await Future<void>.delayed(Duration(milliseconds: 60 + i * i * 4));
        if (!mounted) return;
      }
      setState(() => _lit = pick);
      web.document.getElementById(pick.slug)?.scrollIntoView();
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    web.window.location.href = pick.path;
    // Browsers can keep this page as it was, for the back button.
    if (mounted) setState(() => _lit = null);
  }

  @override
  Component build(BuildContext context) {
    final shown = _filter.apply(component.albums);
    return .fragment([
      ul(
        classes: 'genres gutter${_filter.genres.isEmpty ? '' : ' some'}',
        attributes: {'aria-label': 'Genre'},
        [
          for (final (i, genre) in Genre.values.indexed) ...[
            // The words sit in fixed rows, so no row starts or ends with a stray dash.
            if (i == 4) li(classes: 'row wide', attributes: {'role': 'presentation'}, []),
            if (i == 3 || i == 5) li(classes: 'row small', attributes: {'role': 'presentation'}, []),
            li(classes: i == 3 ? 'ends-wide' : (i == 2 || i == 4 ? 'ends-small' : null), [
              SwellButton(
                genre.label,
                isOn: _filter.genres.contains(genre),
                onClick: () => _show(_filter.toggleGenre(genre)),
              ),
            ]),
          ],
        ],
      ),
      div(classes: 'wall-layout gutter${_filter.layout == .list ? ' as-list' : ''}', [
        _toolbar(shown.length),
        _controls(),
        if (shown.isEmpty)
          p(classes: 'nothing heavy', [.text('Nothing is that perfect.')])
        else if (_filter.layout == .list)
          _list(shown)
        else
          ul(classes: 'wall${_lit == null ? '' : ' picking'}', [
            for (final album in shown) _tile(album),
          ]),
      ]),
    ]);
  }

  Component _list(List<AlbumEntry> shown) {
    return div(classes: 'list-layout', [
      ul(classes: 'list', [
        for (final album in shown) li(key: ValueKey(album.slug), id: album.slug, [AlbumView(album, isInList: true)]),
      ]),
      Scrubber(albums: shown, sections: _filter.sections(shown)),
    ]);
  }

  /// How many are showing, and the switch between layouts. In the same spot in both.
  Component _toolbar(int count) {
    return div(classes: 'toolbar', [
      div(classes: 'tally', [
        span(
          attributes: {'role': 'status'},
          [.text(count == 1 ? '1 album' : '$count albums')],
        ),
        if (_filter.isActive || _from.isNotEmpty || _to.isNotEmpty) SwellButton('Show all', onClick: _reset),
      ]),
      div(
        classes: 'layouts',
        attributes: {'role': 'group', 'aria-label': 'Layout'},
        [
          for (final layout in WallLayout.values)
            SwellButton(
              layout.label,
              isOn: layout == _filter.layout,
              onClick: () => _show(_filter.withLayout(layout)),
            ),
        ],
      ),
    ]);
  }

  Component _controls() {
    final years = [for (final album in component.albums) album.year];
    return div(classes: 'controls', [
      TierVenn(
        picked: _filter.tier,
        // Picking the same tier again lets go of it.
        onPick: (tier) => _show(_filter.withTier(tier == _filter.tier ? .ten : tier)),
      ),
      div(
        classes: 'years',
        attributes: {'role': 'group', 'aria-label': 'Release year'},
        [
          _year('From year', _from, years.reduce(min), (text) => _typeYears(from: text)),
          span([.text('to')]),
          _year('To year', _to, years.reduce(max), (text) => _typeYears(to: text)),
        ],
      ),
      div(
        classes: 'sorts',
        attributes: {'role': 'group', 'aria-label': 'Sort'},
        [
          for (final sort in WallSort.values)
            SwellButton(sort.label, isOn: sort == _filter.sort, onClick: () => _show(_filter.withSort(sort))),
        ],
      ),
      button(type: .button, classes: 'play', onClick: _playSomething, [.text('Play me something')]),
    ]);
  }

  Component _year(String name, String value, int hint, ValueChanged<String> onInput) {
    return input<String>(
      type: .text,
      value: value,
      attributes: {
        'aria-label': name,
        'placeholder': '$hint',
        'inputmode': 'numeric',
        'maxlength': '4',
        'autocomplete': 'off',
      },
      onInput: onInput,
    );
  }

  Component _tile(AlbumEntry album) {
    return li(
      key: ValueKey(album.slug),
      id: album.slug,
      styles: Styles(raw: {'view-transition-name': 'cover-${album.slug}'}),
      [
        a(classes: album == _lit ? 'lit' : null, href: album.path, [
          Cover(title: album.title, src: album.cover, isNamed: true, isLazy: true),
          span(classes: 'caption', [
            span(classes: 'heavy', [.text(album.title)]),
            span([.text(album.artist)]),
            if (album.tier == .perfect) TierName(album.tier),
          ]),
        ]),
      ],
    );
  }
}
