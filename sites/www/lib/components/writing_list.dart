import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../content/writing_item.dart';
import '../theme.dart';
import 'link_list.dart';

/// The full writing list with buttons to show one kind at a time.
///
/// Pre-rendered with everything showing, so it reads fine without JavaScript.
@client
class WritingList extends StatefulComponent {
  const WritingList({required this.items, super.key});

  final List<WritingItem> items;

  @override
  State<WritingList> createState() => _WritingListState();

  @css
  static List<StyleRule> get styles => [
    css('.filters', [
      css('&').styles(raw: {'display': 'flex', 'flex-wrap': 'wrap', 'gap': '10px', 'padding-bottom': '32px'}),
      css('button').styles(
        raw: {
          'min-height': '44px',
          'padding': '0 18px',
          'border': '2px solid $navy',
          'border-radius': '22px',
          'background': paper,
          'color': navy,
          'font': '600 16px/1.6 $sans',
          'cursor': 'pointer',
        },
      ),
      css('button[aria-pressed=true]').styles(raw: {'background': navy, 'color': paper}),
    ]),
  ];
}

class _WritingListState extends State<WritingList> {
  WritingKind? _shown;

  @override
  Component build(BuildContext context) {
    final kinds = WritingKind.values.where((kind) => component.items.any((item) => item.kind == kind));
    return div([
      div(
        classes: 'filters',
        attributes: {'role': 'group', 'aria-label': 'Show'},
        [
          for (final kind in [null, ...kinds])
            button(
              type: .button,
              attributes: {'aria-pressed': '${kind == _shown}'},
              onClick: () => setState(() => _shown = kind),
              [.text(kind?.filterLabel ?? 'All')],
            ),
        ],
      ),
      LinkList.writing(component.items.where((item) => _shown == null || item.kind == _shown)),
    ]);
  }
}
