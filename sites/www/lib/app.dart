import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'components/cv_section.dart';
import 'components/entry.dart';
import 'components/rich_text.dart';
import 'constants/theme.dart';
import 'data/cv.dart' as cv;

/// The single-page CV.
///
/// The site is fully static, so nothing here runs on the client.
///
/// Layout: on wide screens the photo sits in a left column next to the
/// header and content. On narrow screens everything stacks, with the photo
/// between the header and the content.
class App extends StatelessComponent {
  const App({super.key});

  @override
  Component build(BuildContext context) {
    return main_(classes: 'page', [
      header(classes: 'intro', [
        h1([.text(cv.name)]),
        p(classes: 'tagline', [.text(cv.tagline)]),
        p(classes: 'location', [.text(cv.location)]),
        nav(classes: 'links', [
          ul([
            for (final link in cv.links)
              li([
                a(href: link.url, [.text(link.label)]),
              ]),
          ]),
        ]),
      ]),
      div(classes: 'photo', [
        img(src: cv.photo.src, alt: cv.photo.alt, width: 500, height: 540),
      ]),
      div(classes: 'content', [
        CvSection(
          title: 'About',
          children: [
            p(classes: 'summary', rich(cv.summary)),
          ],
        ),
        CvSection(
          title: 'Experience',
          children: [
            ul(classes: 'entries', [
              for (final job in cv.work)
                Entry(
                  title: job.role,
                  subtitle: job.company,
                  subtitleUrl: job.companyUrl,
                  dates: job.dates,
                  note: job.note,
                  highlights: job.highlights,
                ),
            ]),
          ],
        ),
        CvSection(
          title: 'Projects',
          children: [
            ul(classes: 'entries', [
              for (final project in cv.projects)
                Entry(title: project.title, titleUrl: project.url, subtitle: project.description),
            ]),
          ],
        ),
        CvSection(
          title: 'Writing & talks',
          children: [
            ul(classes: 'entries', [
              for (final pub in cv.writingAndTalks)
                Entry(title: pub.title, titleUrl: pub.url, subtitle: pub.publisher, dates: pub.year),
            ]),
          ],
        ),
        CvSection(
          title: 'Skills',
          children: [
            dl(classes: 'skills', [
              for (final group in cv.skills) ...[
                dt([.text(group.category)]),
                dd([.text(group.items.join(' · '))]),
              ],
            ]),
          ],
        ),
        footer(classes: 'footer', [
          p([
            .text('© ${DateTime.now().year} ${cv.name} · Built with '),
            a(href: 'https://jaspr.site', [.text('Jaspr')]),
          ]),
        ]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    // Narrow (default): a single stacked column.
    css('.page').styles(
      display: .grid,
      maxWidth: 680.px,
      margin: .symmetric(horizontal: .auto),
      padding: .symmetric(vertical: (unit * 6).px, horizontal: (unit * 2).px),
      raw: {
        'grid-template-columns': 'minmax(0, 1fr)',
        'grid-template-areas': '"intro" "photo" "content"',
      },
    ),
    css('.intro').styles(raw: {'grid-area': 'intro'}),
    css('.content').styles(raw: {'grid-area': 'content'}),
    css('.photo', [
      css('&').styles(
        maxWidth: 260.px,
        margin: .only(bottom: (unit * 2.4).px),
        raw: {'grid-area': 'photo'},
      ),
      css('img').styles(
        display: .block,
        width: 100.percent,
        height: .auto,
        radius: .circular(4.px),
      ),
    ]),
    // Wide: photo in a left column alongside the header and content.
    css.media(MediaQuery.screen(minWidth: 960.px), [
      css('.page').styles(
        maxWidth: 1000.px,
        gap: Gap(column: (unit * 6).px),
        raw: {
          'grid-template-columns': '250px minmax(0, 1fr)',
          // 1fr on the last row keeps the tall photo from stretching the
          // header row and pushing the content down.
          'grid-template-rows': 'auto 1fr',
          'grid-template-areas': '"photo intro" "photo content"',
        },
      ),
      css('.photo').styles(
        maxWidth: .unset,
        margin: .zero,
        alignSelf: .start,
        raw: {'margin-top': '0.4rem'},
      ),
    ]),
    css('.intro', [
      css('&').styles(padding: .only(bottom: (unit * 2.4).px)),
      css('h1').styles(
        fontFamily: const FontFamily.list([FontFamily('Google Sans Display'), fontStack]),
        fontSize: 2.4.rem,
        fontWeight: .w400,
        lineHeight: 1.2.em,
      ),
      css('.tagline').styles(
        margin: .only(top: (unit * 0.8).px),
        color: colorMuted,
        fontSize: 1.1.rem,
      ),
      css('.location').styles(color: colorMuted, fontSize: 0.9.rem),
    ]),
    css('.links ul').styles(
      display: .flex,
      flexWrap: .wrap,
      gap: Gap.all((unit * 1.2).px),
      margin: .only(top: (unit * 1.6).px),
      padding: .zero,
      listStyle: .none,
    ),
    css('.entries').styles(padding: .zero, listStyle: .none),
    css('.skills', [
      css('&').styles(margin: .zero),
      css('dt').styles(fontWeight: .w500),
      css('dd').styles(
        margin: .only(left: .zero, bottom: (unit * 1).px),
        color: colorMuted,
        fontSize: 0.95.rem,
      ),
    ]),
    css('.footer').styles(
      padding: .only(top: (unit * 2.4).px),
      border: Border.only(
        top: BorderSide(color: colorRule, width: 1.px),
      ),
      color: colorMuted,
      fontSize: 0.85.rem,
    ),
  ];
}
