# Staff Board

The app at staff-board.ericwindmill.com: short lessons on reading music, and a staff to play with, where you drag notes
on, off and around, and the bars rebalance. Built in Flutter, unlike the rest of the site, because it is meant to grow
into a learning app for phones as well.

- `lib/music/`: the notes and the rules, with no idea of a screen.
- `lib/lessons/`: the start page, the lessons, and the page that goes through one.
- `lib/staff/setup.dart`: what a staff starts with, and what can be done with it.
- `lib/staff/stage.dart`: the staff and the star on a page. The free staff and the lessons share it.
- `lib/staff/layout.dart`: turns times and pitches into places on the screen, and back.
- `lib/staff/controller.dart`: the drag in progress, and the springs that move the notes.
- `lib/staff/painters.dart`: the drawing.
- `lib/staff/keys.dart`: the keyboard and screen readers.
- `lib/look/`: colors, pixel boxes, rainbow tails, and the pictures.
- `lib/sound/`: playing notes at exact times. Only the web makes sound so far.
- `lib/staff/grab.dart`: lets notes be dragged without scrolling the page.

## Lessons

`lib/lessons/lessons.dart` has every lesson, as a list of parts: `Tell` explains, `Explore` has a note to move freely,
`Choose` asks a question with a few answers, and `Place` asks to put a note on a letter. To add a lesson, write it there
and add it to the list at the top. The tests go through every lesson on several screen sizes, and check that the answers
are right.

On a computer, the letter keys answer and Enter goes on. Finished lessons are forgotten when the app closes.

## Keys

These are for the free staff. Tab goes to it. There, left and right choose a note, up and down change its pitch, Shift with left or right moves
it, 1 to 6 set its length, Enter adds one after it, Delete removes it, and Space plays. Escape lets go of a dragged note.

The star shows and hides buttons that do the same, for people who can't drag and have no keyboard, such as with a screen
reader on a phone. While they show, a tap on a box adds a note.

## The pictures

Everything is drawn on a grid of 2 by 2 pixels. The star, the clouds and the parts of the notes are drawn by code in
`art/`. This writes them to `assets/`, and where each one is to `lib/look/sheet.dart`:

    node art/export.mjs

The rest of `art/` is the mockups the look came from.

The font is Jersey 15, cut down to Latin letters. It is a web font file (WOFF2), so phone apps will need the full TTF.

## Run it

    flutter run -d chrome

## Build it

    flutter build web --no-web-resources-cdn

The flag bundles the drawing engine with the app. Without it, it is loaded from Google when the page opens.

## Deploy

`.github/workflows/staff_board.yaml` builds every pull request and deploys `main` to Firebase Hosting. It uses the version
of Flutter named there, so change that when moving to a newer one.
