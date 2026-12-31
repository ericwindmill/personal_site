import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../content/album.dart';
import '../content/review_sort.dart';
import '../theme.dart';
import 'album_tile.dart';
import 'album_view.dart';
import 'back_link.dart';
import 'side_tabs.dart';
import 'sort_button.dart';

/// A small wall of the perfect albums, then a review of each one in the same order.
///
/// Pre-rendered newest first, so it reads fine without JavaScript.
@client
class Reviews extends StatefulComponent {
  const Reviews({required this.reviews, super.key});

  final List<AlbumEntry> reviews;

  @override
  State<Reviews> createState() => _ReviewsState();

  @css
  static List<StyleRule> get styles => [
    css('.index', [
      css('&').styles(raw: {'padding-top': 'clamp(20px, 2.4vw, 32px)', 'padding-bottom': 'clamp(40px, 5vw, 72px)'}),
      css('& > *').styles(raw: {'max-width': contentWidth, 'margin': '0 auto'}),
      css('.sorts').styles(
        raw: {'justify-content': 'center', 'margin-bottom': '16px', 'color': dim, 'font-size': '15px'},
      ),
      css('.wall').styles(
        raw: {'grid-template-columns': 'repeat(auto-fill, minmax(clamp(150px, 15vw, 168px), 1fr))'},
      ),
      css('.caption .heavy').styles(raw: {'font-size': '19px'}),
    ]),
    css('.reviews > li', [
      css('&').styles(
        raw: {'padding': 'clamp(36px, 5vw, 72px) 0 clamp(64px, 9vw, 128px)', 'border-top': '1px solid $white'},
      ),
    ]),
  ];
}

class _ReviewsState extends State<Reviews> with ViewTransitionMixin {
  ReviewSort _sort = .newestReview;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    // The first build has to match the pre-rendered page, so read the address right after it.
    context.binding.addPostFrameCallback(() {
      final sort = ReviewSort.fromQuery(Uri.parse(web.window.location.href).queryParameters);
      BackLink.remember(sort.toPath());
      if (sort != _sort) setState(() => _sort = sort);
    });
  }

  void _show(ReviewSort sort) {
    web.window.history.replaceState(null, '', sort.toPath());
    BackLink.remember(sort.toPath());
    setStateWithViewTransition(() => _sort = sort);
  }

  void _shuffle() => web.window.location.href = component.reviews[Random().nextInt(component.reviews.length)].path;

  @override
  Component build(BuildContext context) {
    final reviews = _sort.apply(component.reviews);
    return .fragment([
      const hr(classes: 'divider'),
      SideTabs(onShuffle: _shuffle),
      div(classes: 'index gutter', [
        div(
          classes: 'sorts',
          attributes: {'role': 'group', 'aria-label': 'Sort'},
          [
            for (final field in ReviewSortField.values)
              if (field == _sort.field)
                SortButton(
                  field.label,
                  order: _sort.label,
                  isDescending: !_sort.isReversed,
                  onClick: () => _show(_sort.reversed),
                )
              else
                SortButton(
                  field.label,
                  order: null,
                  isDescending: true,
                  nextOrder: ReviewSort.by(field).label,
                  onClick: () => _show(.by(field)),
                ),
          ],
        ),
        ul(classes: 'wall', [
          for (final album in reviews)
            li(
              key: ValueKey(album.slug),
              // The big cover further down has the name that glides to the album's page.
              styles: Styles(raw: {'view-transition-name': 'tile-${album.slug}'}),
              [AlbumTile(album, href: '${_sort.toPath()}#${album.slug}', hasTier: false)],
            ),
        ]),
      ]),
      ul(classes: 'reviews gutter', [
        for (final album in reviews) li(key: ValueKey(album.slug), id: album.slug, [AlbumView(album, isInList: true)]),
      ]),
    ]);
  }
}
