# Adding an album

1. Add a Markdown file here. Its name becomes the address, so `london-calling.md` is `/london-calling`.
2. Add a square cover with the same name to `web/covers/`, such as `london-calling.jpg`. About 1000 by 1000 pixels is
   plenty. Until there is one, the site shows the title instead.
3. If it's a new artist, add them to `artists.yaml` and name their one featured album. Every other album of theirs
   shows up on that album's page by itself.

```markdown
---
title: "London Calling"
artists: [the-clash]           # from artists.yaml, more than one for a collaboration
year: 1979
tier: Masterpiece              # 10/10, Masterpiece or Perfect
genres: [Punk, Rock]           # Rock, Pop, Hip Hop, Country, Dance, R&B, Punk
tracks: ["Track", "Track"]     # optional, one to three
found: "college"               # optional, when you found it
links:                         # optional
  Spotify: https://…
---

The write-up, in Markdown. A few sentences to a few paragraphs, or one to two sentences if it isn't featured.
```

A mistake, such as a tier that doesn't exist, stops the build with a message naming the file. Fields the site doesn't
know, such as credits, are ignored.

`placeholder: true` marks an entry whose tier, genres and words are stand-ins. Delete the line once they're real.
