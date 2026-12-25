# Pixel art

Draws the design mockups: hills, sky, star flowers, the sleeping star and the notes, all from code. Open `art.html` in a
browser and call `go()` in the console, which returns every picture as base64 PNG.

- `art.js`: the drawing tools, with the light and the color ramps.
- `boards.js`: the three mockups, each for a computer and a phone.
- `round2.js`: the second round, four boards from closest to freest: clouds at night, moon and star teacher, constellation,
  and a deck of notes. Open `round2.html` and call `go()`, or `go('G')` for one board.
- `round3.js`: the third round, which joins the moon and star teacher with the constellation, in the clouds (H writing, I playing)
  and at the observatory (J writing, K playing). Open `round3.html` and call `go('HIJK')`.
