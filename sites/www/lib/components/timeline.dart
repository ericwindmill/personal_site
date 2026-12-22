import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../content/jobs.dart';
import '../theme.dart';
import 'rich_text.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// The work history. On wide screens it's a horizontal strip, one block per job, with a marker
/// that follows the pointer and a panel for the picked job. On narrow screens it's a vertical list.
@client
class Timeline extends StatefulComponent {
  const Timeline({required this.year, required this.month, super.key});

  /// When the page was built. Passed in so the browser agrees with the pre-rendered page.
  final int year;
  final int month;

  @override
  State<Timeline> createState() => _TimelineState();

  @css
  static List<StyleRule> get styles => [
    css('.strip', [
      css('.strip-years').styles(raw: {'display': 'flex', 'padding-bottom': '8px'}),
      css('.strip-years span').styles(
        raw: {
          'flex': '1 1 0',
          'padding-left': '12px',
          'font': '15px/1.6 $sans',
          'font-variant-numeric': 'tabular-nums',
        },
      ),
      css('.strip-jobs').styles(raw: {'position': 'relative', 'display': 'flex', 'height': '240px'}),
      css('button', [
        css('&').styles(
          raw: {
            'position': 'relative',
            'flex': 'none',
            'display': 'flex',
            'flex-direction': 'column',
            'justify-content': 'space-between',
            'align-items': 'flex-start',
            'padding': '16px 12px 28px',
            'border': '0',
            'border-radius': '0',
            'color': 'inherit',
            'text-align': 'left',
            'cursor': 'pointer',
          },
        ),
        css('&::after').styles(
          raw: {
            'content': '""',
            'position': 'absolute',
            'inset': 'auto 0 0',
            'height': '0',
            'background': navy,
            'transition': 'height .2s',
          },
        ),
        css('&:hover::after').styles(raw: {'height': '6px'}),
        css('&[aria-pressed=true]::after').styles(raw: {'height': '12px'}),
        css('&:focus-visible').styles(raw: {'outline-offset': '-6px'}),
        css('&:nth-of-type(${jobs.length}) .strip-company').styles(raw: {'font-size': '38px'}),
      ]),
      css('.strip-company').styles(raw: {'font': '500 22px/1.1 $serif'}),
      css('.strip-role').styles(raw: {'font': '16px/1.3 $sans'}),
      css('.marker').styles(
        raw: {
          'position': 'absolute',
          'top': '-40px',
          'bottom': '0',
          'width': '2px',
          'background': ink,
          'pointer-events': 'none',
          'transform': 'translateX(-2px)',
        },
      ),
      css('.marker-label', [
        css('&').styles(
          raw: {
            'position': 'absolute',
            'top': '-48px',
            'padding': '4px 10px',
            'background': ink,
            'color': paper,
            'font': '15px/1.5 $sans',
            'white-space': 'nowrap',
            'pointer-events': 'none',
          },
        ),
        css('&.before').styles(raw: {'transform': 'translateX(-100%)'}),
      ]),
      css('.panel').styles(
        raw: {
          'display': 'grid',
          'grid-template-columns': 'minmax(0, 1fr) minmax(0, 1.4fr)',
          'gap': '4px 48px',
          'padding-top': '32px',
        },
      ),
      css('.panel h3').styles(raw: {'font-size': '30px', 'line-height': '1.2'}),
      css('.panel-dates').styles(raw: {'margin-top': '6px', 'font': '17px/1.6 $sans'}),
      css('.job-role').styles(raw: {'margin': '5px 0 8px'}),
    ]),
    css('.job-role').styles(raw: {'font-weight': '600'}),
    css('.job-list', [
      css('&').styles(raw: {'display': 'none'}),
      css('& > div').styles(raw: {'display': 'grid', 'grid-template-columns': '92px minmax(0, 1fr)'}),
      css('.job-years').styles(raw: {'display': 'flex', 'flex-direction': 'column'}),
      css('.job-years span').styles(
        raw: {
          'flex': '1 0 46px',
          'padding': '8px 0 0 20px',
          'border-top': '1px solid $ink',
          'font': '15px/1.6 $sans',
          'font-variant-numeric': 'tabular-nums',
        },
      ),
      css('.job-body').styles(raw: {'padding': '4px 20px 30px 18px'}),
      css('h3').styles(raw: {'font-size': '28px', 'line-height': '1.2'}),
      css('.job-role').styles(raw: {'margin': '4px 0 8px', 'line-height': '1.35'}),
    ]),
    css.media(narrow, [
      css('.strip').styles(raw: {'display': 'none'}),
      css('.job-list').styles(raw: {'display': 'block'}),
    ]),
  ];
}

class _TimelineState extends State<Timeline> {
  int _picked = jobs.length - 1;

  /// Where the pointer is along the strip, from 0 to 1, or null for today.
  double? _pointer;

  int get _firstYear => jobs.first.from;
  int get _years => component.year + 1 - _firstYear;

  void _scrub(web.Event event) {
    final strip = (event.currentTarget as web.Element).getBoundingClientRect();
    final x = ((event as web.MouseEvent).clientX - strip.left) / strip.width;
    setState(() => _pointer = x.clamp(0, _today));
  }

  /// The end of the current month.
  double get _today => (component.year - _firstYear + component.month / 12) / _years;

  @override
  Component build(BuildContext context) {
    return div([_strip(), _list()]);
  }

  Component _strip() {
    final at = _pointer ?? _today;
    final month = (at * _years * 12).floor();
    final when = at == _today ? 'Today' : '${_months[month % 12]} ${_firstYear + month ~/ 12}';
    final left = '${(at * 100).toStringAsFixed(2)}%';

    return div(classes: 'strip', [
      div(
        classes: 'strip-years',
        attributes: {'aria-hidden': 'true'},
        [
          for (var year = _firstYear; year <= component.year; year++) span([.text('$year')]),
        ],
      ),
      div(
        classes: 'strip-jobs',
        events: {'mousemove': _scrub, 'mouseleave': (_) => setState(() => _pointer = null)},
        [
          for (final (i, job) in jobs.indexed)
            button(
              type: .button,
              attributes: {'aria-pressed': '${i == _picked}'},
              styles: Styles(
                raw: {
                  'width': '${(((endOf(i) ?? component.year + 1) - job.from) / _years * 100).toStringAsFixed(3)}%',
                  'background': job.color,
                },
              ),
              onClick: () => setState(() => _picked = i),
              [
                span(classes: 'strip-company', [.text(job.company)]),
                span(classes: 'strip-role', [.text(job.role)]),
              ],
            ),
          span(
            classes: 'marker',
            attributes: {'aria-hidden': 'true'},
            styles: Styles(raw: {'left': left}),
            [],
          ),
          span(
            classes: at > .5 ? 'marker-label before' : 'marker-label',
            attributes: {'aria-hidden': 'true'},
            styles: Styles(raw: {'left': left}),
            [.text(when)],
          ),
        ],
      ),
      div(
        classes: 'panel gutter',
        attributes: {'aria-live': 'polite'},
        [
          div([
            h3([.text(jobs[_picked].company)]),
            p(classes: 'panel-dates', [.text('${jobs[_picked].from} to ${endOf(_picked) ?? 'now'}')]),
          ]),
          div([
            p(classes: 'job-role', [.text(jobs[_picked].role)]),
            p(rich(jobs[_picked].about)),
          ]),
        ],
      ),
    ]);
  }

  Component _list() {
    return div(classes: 'job-list', [
      for (final (i, job) in jobs.indexed.toList().reversed)
        div([
          div(classes: 'job-years', styles: Styles(raw: {'background': job.color}), [
            for (var year = (endOf(i) ?? component.year + 1) - 1; year >= job.from; year--) span([.text('$year')]),
          ]),
          div(classes: 'job-body', [
            h3([.text(job.company)]),
            p(classes: 'job-role', [.text(job.role)]),
            p(rich(job.about)),
          ]),
        ]),
    ]);
  }
}
