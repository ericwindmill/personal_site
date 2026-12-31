import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../content/album.dart';
import '../content/wall_filter.dart';
import '../theme.dart';
import 'album_panel.dart';
import 'album_view.dart';
import 'back_link.dart';
import 'cover.dart';
import 'icons.dart';
import 'scrubber.dart';
import 'side_tabs.dart';
import 'star.dart';
import 'swell.dart';
import 'tier_venn.dart';

/// Every album, with the controls that sort and filter them.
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
    css('.wall-layout').styles(
      raw: {
        'display': 'grid',
        'grid-template-columns': 'minmax(0, 1fr)',
        'gap': '32px',
        'padding-top': 'clamp(32px, 3.6vw, 48px)',
      },
    ),

    // One row under the introduction. On phones it is a drawer instead.
    css('.filters', [
      css('&').styles(
        raw: {
          'position': 'static',
          'display': 'grid',
          'grid-template-columns': '20% minmax(0, 1fr) 20%',
          'align-items': 'center',
          'gap': '24px clamp(20px, 3vw, 56px)',
          'width': 'auto',
          'height': 'auto',
          'margin': '0',
          'padding': '0',
          'border': '0',
          'overflow': 'visible',
          'background': 'none',
          'color': 'inherit',
        },
      ),
      css('.venn').styles(raw: {'max-width': '300px'}),
      css('.years').styles(raw: {'justify-self': 'end'}),
      css('.done').styles(raw: {'display': 'none'}),
      css.media(narrow, [
        css('&').styles(
          raw: {
            'position': 'fixed',
            'inset': 'auto 0 0',
            'grid-template-columns': 'minmax(0, 1fr)',
            'justify-items': 'center',
            'gap': '26px',
            'max-width': 'none',
            'max-height': '90dvh',
            'padding': '28px $gutter 0',
            'border-top': '2px solid $white',
            'overflow': 'hidden auto',
            'overscroll-behavior': 'contain',
            'scrollbar-width': 'none',
            'background': black,
            'color': white,
          },
        ),
        css('&:not(:popover-open)').styles(raw: {'display': 'none'}),
        css('&:popover-open').styles(raw: {'animation': 'drawer-in .35s cubic-bezier(.2, .8, .3, 1)'}),
        css('&::backdrop').styles(raw: {'background': 'rgb(0 0 0 / .7)'}),
        css('.genres').styles(raw: {'order': '-1'}),
        css('.years').styles(raw: {'justify-self': 'center', 'margin-bottom': '10px', 'font-size': '28px'}),
        css('.done').styles(
          raw: {
            'position': 'sticky',
            'bottom': '0',
            'display': 'block',
            'width': 'calc(100% + 2 * $gutter)',
            'min-height': '64px',
            'padding-bottom': 'env(safe-area-inset-bottom)',
            'background': white,
            'color': black,
            'font-size': '22px',
            'font-weight': '500',
            'letter-spacing': '-.03em',
          },
        ),
      ]),
    ]),
    css.keyframes('drawer-in', {
      'from': const Styles(raw: {'transform': 'translateY(100%)'}),
    }),
    // The page stays put behind the drawer.
    css('html:has(.filters:popover-open)').styles(raw: {'overflow': 'hidden'}),

    css('.genres', [
      css('&').styles(
        raw: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          'justify-content': 'center',
          'gap': '0 .26em',
          'font-size': 'min(3.1vw, 56px)',
          'line-height': '1.25',
        },
      ),
      css('li').styles(raw: {'display': 'flex', 'gap': '.26em'}),
      css('li:not(:last-child)::after').styles(raw: {'content': '"-" / ""', 'font-weight': '900'}),
      css('.row').styles(raw: {'flex-basis': '100%'}),
      css('.row::after, .row.small, .ends-wide::after').styles(raw: {'display': 'none'}),
      css('.swell').styles(raw: {'justify-items': 'center'}),
      css.media(narrow, [
        css('&').styles(raw: {'font-size': 'min(8.4vw, 52px)'}),
        css('.row.small, .ends-wide::after').styles(raw: {'display': 'block'}),
        css('.row.wide, .ends-small::after').styles(raw: {'display': 'none'}),
      ]),
      css('.swell > span').styles(raw: {'font-weight': '900', 'transition': 'font-weight .25s, color .25s'}),
      css('&.some .swell:not([aria-pressed=true]):not(:hover) > span').styles(
        raw: {'font-weight': '200', 'color': dim},
      ),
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
    css('.divider').styles(
      raw: {
        'height': '1px',
        'margin': 'clamp(32px, 4vw, 56px) $gutter 0',
        'border': '0',
        'background': white,
      },
    ),
    // Quiet, so the filters above and the covers below stand out.
    css('.toolbar', [
      css('&').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': '20% minmax(0, 1fr) 20%',
          'align-items': 'center',
          'gap': '8px clamp(20px, 3vw, 56px)',
          'color': dim,
          'font-size': '15px',
          'white-space': 'nowrap',
        },
      ),
      css('.tally').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '0 12px'}),
      css('.arrange').styles(
        raw: {'display': 'flex', 'align-items': 'center', 'justify-content': 'center', 'gap': '28px'},
      ),
      css('.open-filters').styles(raw: {'display': 'none'}),
      css.media(narrow, [
        css('&').styles(raw: {'grid-template-columns': 'auto minmax(0, 1fr) auto', 'column-gap': '14px'}),
        css('.open-filters').styles(raw: {'display': 'block', 'order': '-3', 'font-size': '17px'}),
        // The sorts and the switch land in different rows.
        css('.arrange').styles(raw: {'display': 'contents'}),
        css('.tally').styles(raw: {'order': '-2'}),
        css('.layout-switch').styles(raw: {'order': '-1'}),
        css('.sorts').styles(raw: {'grid-column': '1 / -1', 'gap': '24px'}),
      ]),
    ]),
    css('.sorts', [
      css('&').styles(raw: {'display': 'flex', 'gap': '24px'}),
      css('button').styles(
        raw: {
          'display': 'flex',
          'align-items': 'center',
          'gap': '5px',
          'min-height': '44px',
          'transition': 'color .2s',
        },
      ),
      css('button:hover, button[aria-pressed=true]').styles(raw: {'color': white}),
      css('button[aria-pressed=true]').styles(raw: {'font-weight': '600'}),
      css('path').styles(raw: {'transition': 'opacity .2s, stroke-width .2s'}),
      css('.ascending .down, .descending .up').styles(raw: {'opacity': '.35', 'stroke-width': '1.5'}),
      css('.ascending .up, .descending .down').styles(raw: {'stroke-width': '3.5'}),
    ]),
    css('.layout-switch', [
      css('&').styles(raw: {'display': 'grid', 'place-items': 'center', 'min-height': '44px', 'font-size': '14px'}),
      css('.track').styles(
        raw: {
          'position': 'relative',
          'display': 'grid',
          'grid-template-columns': '32px 32px',
          'place-items': 'center',
          'height': '28px',
          'border-radius': '14px',
          'background': '#3A3A3A',
          'color': gray,
        },
      ),
      css('.track::before').styles(
        raw: {
          'content': '""',
          'position': 'absolute',
          'inset': '2px auto 2px 2px',
          'width': '30px',
          'border-radius': '12px',
          'background': gray,
          'transition': 'transform .25s cubic-bezier(.2, .8, .3, 1)',
        },
      ),
      css('.icon').styles(raw: {'position': 'relative', 'transition': 'color .25s'}),
      css('&[aria-checked=true] .track::before').styles(raw: {'transform': 'translateX(30px)'}),
      css(
        '&[aria-checked=false] .icon:first-child, &[aria-checked=true] .icon:last-child',
      ).styles(raw: {'color': black}),
      css('&:hover .track::before').styles(raw: {'background': white}),
    ]),
    css('.years', [
      css('&').styles(
        raw: {'display': 'flex', 'align-items': 'baseline', 'gap': '.3em', 'font-size': 'clamp(20px, 2.4vw, 34px)'},
      ),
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
    css('.tiers', [
      css('&').styles(
        raw: {'--heading': 'clamp(40px, 5.6vw, 84px)', 'display': 'grid', 'grid-template-columns': 'minmax(0, 1fr)'},
      ),
      css('> section > h2').styles(raw: {'padding-bottom': '.4em', 'font-size': 'var(--heading)'}),
      css('> section + section').styles(raw: {'margin-top': 'clamp(56px, 7vw, 104px)'}),
      // Jumping to the first album of a tier keeps its heading in view.
      css('.list > li:first-child').styles(raw: {'scroll-margin-top': 'calc(var(--heading) * 1.6)'}),
    ]),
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
    css('.nothing .medium').styles(raw: {'font-size': 'clamp(34px, 5vw, 72px)'}),
    css('.nothing .pill').styles(raw: {'margin-top': '24px'}),
  ];
}

class _WallState extends State<Wall> with ViewTransitionMixin {
  WallFilter _filter = const WallFilter();

  // What is typed in the year boxes, which may not be a whole year yet.
  String _from = '';
  String _to = '';

  /// The album lit up while a random one is being picked.
  AlbumEntry? _lit;

  web.MediaQueryList? _isNarrow;
  JSFunction? _onResize;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    // Turning a phone sideways can make room for the row, which can't be an open drawer.
    _isNarrow = web.window.matchMedia('(max-width: 820px)');
    _isNarrow?.addEventListener('change', _onResize = ((web.Event _) => _closeDrawer()).toJS);
    // The first build has to match the pre-rendered page, so read the address right after it.
    context.binding.addPostFrameCallback(() {
      final filter = WallFilter.fromQuery(Uri.parse(web.window.location.href).queryParameters);
      BackLink.remember(filter.toPath());
      if (filter.toPath() == const WallFilter().toPath()) return;
      setState(() {
        _filter = filter;
        _from = '${filter.from ?? ''}';
        _to = '${filter.to ?? ''}';
      });
    });
  }

  @override
  void dispose() {
    _isNarrow?.removeEventListener('change', _onResize);
    super.dispose();
  }

  bool get _isDrawerOpen => web.document.querySelector('.filters:popover-open') != null;

  void _closeDrawer() {
    if (_isDrawerOpen) (web.document.getElementById('filters') as web.HTMLElement).hidePopover();
  }

  void _show(WallFilter filter) {
    if (filter.toPath() == _filter.toPath()) return;
    web.window.history.replaceState(null, '', filter.toPath());
    BackLink.remember(filter.toPath());
    if (_isDrawerOpen) {
      // The gliding covers would be drawn on top of the drawer.
      setState(() => _filter = filter);
    } else {
      setStateWithViewTransition(() => _filter = filter);
    }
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
  Future<void> _shuffle() async {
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
    if (pick.isPerfect) {
      web.window.location.href = pick.path;
    } else {
      (web.document.getElementById(_panelId(pick)) as web.HTMLElement?)?.showPopover();
    }
    // Browsers can keep this page as it was, for the back button.
    if (mounted) setState(() => _lit = null);
  }

  @override
  Component build(BuildContext context) {
    final shown = _filter.apply(component.albums);
    return .fragment([
      const hr(classes: 'divider'),
      SideTabs(onShuffle: _shuffle),
      div(classes: 'wall-layout gutter', [
        _filters(shown.length),
        _toolbar(shown.length),
        if (shown.isEmpty)
          div(classes: 'nothing', [
            p(classes: 'medium', [.text('Nothing is that perfect.')]),
            button(type: .button, classes: 'pill', onClick: _reset, [.text('Show all albums')]),
          ])
        else if (_filter.layout == .list)
          _list(shown)
        else
          _tiers(
            shown,
            (albums) => ul(classes: 'wall${_lit == null ? '' : ' picking'}', [
              for (final album in albums) _tile(album),
            ]),
          ),
      ]),
    ]);
  }

  /// Lays out [shown] with [layOut]. When it's sorted by tier, each tier gets a heading and a layout of its own.
  Component _tiers(List<AlbumEntry> shown, Component Function(List<AlbumEntry> albums) layOut) {
    if (_filter.sort.field != .tier) return layOut(shown);
    return div(classes: 'tiers', [
      for (final (:start, :count, label: _, mark: _) in _filter.sections(shown))
        if (shown[start].tier case final tier)
          section(
            key: ValueKey(tier),
            attributes: {'aria-labelledby': 'tier-${tier.name}'},
            [
              h2(id: 'tier-${tier.name}', [.text(tier.heading)]),
              layOut(shown.sublist(start, start + count)),
            ],
          ),
    ]);
  }

  Component _list(List<AlbumEntry> shown) {
    return div(classes: 'list-layout', [
      _tiers(
        shown,
        (albums) => ul(classes: 'list', [
          for (final album in albums) li(key: ValueKey(album.slug), id: album.slug, [AlbumView(album, isInList: true)]),
        ]),
      ),
      Scrubber(albums: shown, sections: _filter.sections(shown)),
    ]);
  }

  /// How many are showing, and what to do with them.
  Component _toolbar(int count) {
    final active = _filter.count;
    return div(classes: 'toolbar', [
      button(
        type: .button,
        classes: 'pill open-filters',
        attributes: {'popovertarget': 'filters'},
        [.text(active == 0 ? 'Filters' : 'Filters ($active)')],
      ),
      div(classes: 'tally', [
        span(
          attributes: {'role': 'status'},
          [.text(_albums(count))],
        ),
        if (_filter.isActive || _from.isNotEmpty || _to.isNotEmpty) SwellButton('Show all', onClick: _reset),
      ]),
      div(classes: 'arrange', [
        div(
          classes: 'sorts',
          attributes: {'role': 'group', 'aria-label': 'Sort'},
          [for (final field in SortField.values) _sort(field)],
        ),
        button(
          type: .button,
          classes: 'layout-switch',
          attributes: {
            'role': 'switch',
            'aria-checked': '${_filter.layout == .list}',
            'aria-label': 'List view',
            'title': _filter.layout == .list ? 'Show as a grid' : 'Show as a list',
          },
          onClick: () => _show(_filter.withLayout(_filter.layout == .list ? .grid : .list)),
          const [
            span(classes: 'track', [Icons.grid, Icons.list]),
          ],
        ),
      ]),
    ]);
  }

  /// Picks this way of sorting, or turns it around if it's already picked.
  Component _sort(SortField field) {
    final current = _filter.sort;
    final isOn = current.field == field;
    final next = isOn ? current.reversed : WallSort.by(field);
    return button(
      type: .button,
      classes: !isOn ? null : (current.isReversed ? 'descending' : 'ascending'),
      attributes: {
        'aria-pressed': '$isOn',
        'aria-label': isOn ? '${field.label}: ${current.label}' : field.label,
        'title': isOn ? current.label : next.label,
      },
      onClick: () => _show(_filter.withSort(next)),
      [
        Icons.upDown,
        span([.text(isOn && field == .title ? current.label : field.label)]),
      ],
    );
  }

  static String _albums(int count) => count == 1 ? '1 album' : '$count albums';

  Component _filters(int count) {
    final years = [for (final album in component.albums) album.year];
    return div(
      id: 'filters',
      classes: 'filters',
      attributes: {'popover': '', 'role': 'group', 'aria-label': 'Filters'},
      [
        TierVenn(
          picked: _filter.tier,
          // Picking the same tier again lets go of it.
          onPick: (tier) => _show(_filter.withTier(tier == _filter.tier ? .ten : tier)),
        ),
        _genres(),
        div(
          classes: 'years',
          attributes: {'role': 'group', 'aria-label': 'Release year'},
          [
            _year('From year', _from, years.reduce(min), (text) => _typeYears(from: text)),
            span([.text('to')]),
            _year('To year', _to, years.reduce(max), (text) => _typeYears(to: text)),
          ],
        ),
        button(
          type: .button,
          classes: 'done',
          attributes: {'popovertarget': 'filters', 'popovertargetaction': 'hide'},
          [.text('Show ${_albums(count)}')],
        ),
      ],
    );
  }

  Component _genres() {
    return ul(
      classes: 'genres${_filter.genres.isEmpty ? '' : ' some'}',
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
    );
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

  static String _panelId(AlbumEntry album) => 'about-${album.slug}';

  /// A cover. Perfect albums open their page, and the rest open a panel.
  Component _tile(AlbumEntry album) {
    final classes = album == _lit ? 'tile lit' : 'tile';
    final face = [
      Cover(title: album.title, src: album.smallCover ?? album.cover, isNamed: true, isLazy: true),
      span(classes: 'caption', [
        span(classes: 'heavy', [.text(album.title)]),
        span([.text(album.artist)]),
        if (album.isPerfect) TierName(album.tier),
      ]),
    ];
    return li(
      key: ValueKey(album.slug),
      id: album.slug,
      styles: Styles(raw: {'view-transition-name': 'cover-${album.slug}'}),
      [
        if (album.isPerfect)
          a(classes: classes, href: album.path, face)
        else ...[
          button(type: .button, classes: classes, attributes: {'popovertarget': _panelId(album)}, face),
          AlbumPanel(album, id: _panelId(album)),
        ],
      ],
    );
  }
}
