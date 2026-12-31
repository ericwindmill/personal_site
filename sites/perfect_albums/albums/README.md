# Adding an album

1. Add a Markdown file here. Its name becomes the address, so `london-calling.md` is `/london-calling`.
2. Add a square cover with the same name to `web/covers/`, such as `london-calling.jpg`. About 1000 by 1000 pixels is
   plenty. Until there is one, the site shows the title instead.
3. If it's a new artist, add them to `artists.yaml`.

A `Perfect` album gets its own page and goes on the home page, newest first. Every other album by the same artist shows
up on that page by itself. All albums are on the wall, where the ones that aren't perfect open in a small panel.

```markdown
---
title: "London Calling"
artists: [the-clash]           # from artists.yaml, more than one for a collaboration
year: 1979
label: CBS                     # optional, the record label. Use quotes if it has a colon
written: 2026-12-30            # the day you wrote it, needed once it's Perfect. Add a time, like 2026-12-30 14:05,
                               # to order two from the same day
tier: Masterpiece              # 10/10, Masterpiece or Perfect
genres: [Punk, Rock]           # Rock, Pop, Hip Hop, Country, Dance, R&B, Punk
tracks: ["Track", "Track"]     # optional, one to three
found: "college"               # optional, when you found it
links:                         # optional
  Spotify: https://…
hidden: true                   # optional, takes the album off the site
---

The write-up, in Markdown. A Perfect one starts with "London Calling is a perfect album." by itself, so leave that out. A few sentences to a few paragraphs, or one to two sentences if it isn't Perfect.
It can stay blank until you get to it.
```

A mistake, such as a tier that doesn't exist, stops the build with a message naming the file. Fields the site doesn't
know, such as credits, are ignored.

`hidden/` is for albums that aren't written yet or have `hidden: true`, to show what's left at a glance. The folder
doesn't hide anything by itself. To publish one, write it, delete its `hidden` and `placeholder` lines, and move the file
up here.

`hidden: true` keeps an album off the site. To hide everything by an artist, put `hidden: true` under their name in
`artists.yaml`.

`placeholder: true` marks an entry whose tier, genres and words are stand-ins. Delete the line once they're real.
