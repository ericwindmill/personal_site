import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/album.dart';
import '../theme.dart';
import 'star.dart';

/// The year, tier and genres of an album, in a row.
class AlbumFacts extends StatelessComponent {
  const AlbumFacts(this.album, {super.key});

  final AlbumEntry album;

  @override
  Component build(BuildContext context) {
    return ul(classes: 'facts', [
      li([.text('${album.year}')]),
      li([TierName(album.tier)]),
      for (final genre in album.genres) li([.text(genre.label)]),
      if (album.found case final found?) li([.text('Found: $found')]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.facts', [
      css('&').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'font-weight': '500'}),
      css('li:not(:last-child)::after').styles(raw: {'content': '"-" / ""', 'margin': '0 .4em'}),
    ]),
    css('.write-up', [
      css('&').styles(raw: {'max-width': '34em'}),
      css('p + p').styles(raw: {'margin-top': '1em'}),
    ]),
  ];
}

/// The day Eric wrote about an album, if it's known.
class WrittenOn extends StatelessComponent {
  const WrittenOn(this.album, {super.key});

  final AlbumEntry album;

  static const _months = [
    ...['January', 'February', 'March', 'April', 'May', 'June', 'July'],
    ...['August', 'September', 'October', 'November', 'December'],
  ];

  @override
  Component build(BuildContext context) {
    final day = album.written;
    if (day == null) return const .fragment([]);
    return p(classes: 'written', [
      Component.element(
        tag: 'time',
        attributes: {'datetime': day.toIso8601String().substring(0, 10)},
        children: [.text('${_months[day.month - 1]} ${day.day}, ${day.year}')],
      ),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.written').styles(raw: {'color': dim, 'font-size': '17px', 'line-height': '1.3'}),
  ];
}

class PlaceholderNote extends StatelessComponent {
  const PlaceholderNote({super.key});

  @override
  Component build(BuildContext context) =>
      p(classes: 'placeholder', [.text('Placeholder: the tier, genres and words here aren’t real yet')]);

  @css
  static List<StyleRule> get styles => [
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
  ];
}

class TrackList extends StatelessComponent {
  const TrackList(this.tracks, {required this.label, super.key});

  final List<String> tracks;
  final Component label;

  @override
  Component build(BuildContext context) {
    return div(classes: 'tracks', [
      label,
      ul([
        for (final track in tracks) li([.text(track)]),
      ]),
    ]);
  }
}
