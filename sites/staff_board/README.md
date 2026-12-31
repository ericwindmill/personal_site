# Staff Board

The app at staff-board.ericwindmill.com. Its first page leads to everything it can do: short lessons on reading music,
and a staff to play with, where you drag notes on, off and around, and the bars rebalance. Built in Flutter, unlike the rest of the site, because it is meant to grow
into a learning app for phones as well.

- `content/`: every text, and the lessons. See below.
- `lib/content/`: reads those files.
- `lib/main.dart`: the addresses, and which page is behind each entry of the menu.
- `lib/music/`: the notes and the rules, with no idea of a screen.
- `lib/piano/`: the piano keys that go with the staff in lessons, or take its place.
- `lib/lessons/`: what a lesson is made of, and the page that goes through one.
- `lib/staff/setup.dart`: what a staff starts with, and what can be done with it.
- `lib/staff/stage.dart`: the staff and the star on a page. The free staff and the lessons share it.
- `lib/staff/layout.dart`: turns times and pitches into places on the screen, and back.
- `lib/staff/controller.dart`: the drag in progress, and the springs that move the notes.
- `lib/staff/palette.dart`: the boxes with notes to drag.
- `lib/staff/painters.dart`: the drawing.
- `lib/staff/keys.dart`: the keyboard and screen readers.
- `lib/look/`: colors, pixel boxes, the page with a menu, rainbow tails, and the pictures.
- `lib/tutorial/`: short animations that show how the staff works. See below.
- `lib/saved/`: what the app remembers on this device. Only the web remembers so far.
- `lib/sound/`: playing notes at exact times. Only the web makes sound so far.
- `lib/staff/grab.dart`: lets notes be dragged without scrolling the page.

## Changing the words

Everything on the screen comes from the YAML files in `content/`, so most edits need no code:

- `app.yaml`: the first page and its menu.
- `learn.yaml`: the chapters with their lessons, in order, and the words all of them share, such as on buttons.
- `lessons/`: a file for each lesson.
- `free-play.yaml`: the words of the free staff.
- `tutorial.yaml`: what goes with the animations.

Put quotes around a text with a colon and a space in it: `tell: "This is a staff: five lines."` Words in {braces} are
filled in by the app. `flutter test test/content_test.dart` finds typos in a few seconds and says where they are, and
pull requests run it too. While the app runs, press R (hot restart) to see an edit.

Still in the code are what only screen readers say about the free staff, and the names of notes, places and beats, such
as "on the middle line", because those are put together from the music.

To add something to the menu, add it to `app.yaml`. It says "Soon" until `_tools` in `lib/main.dart` has a page for its
id.

## Lessons

A lesson is a list of parts. Each has a kind with what the star says, and `notes`, from A3 to C6, or from C2 to E4 with
a bass clef. Middle C is C4. Notes that are too low or too high for the staff get ledger lines. A note is a quarter note
unless a length comes after it: `[G4, A4 half, B4 whole]`. A sharp or a flat goes before the
number: `[F#4, Bb4]`. The staff shows its sign only where it needs one: once in each bar, with a natural where it is
canceled. Without `bars`, every sharp and flat has a sign. Silence is a `rest`, which can have a length too: `rest half`.
The lengths are whole, dotted half, half, dotted quarter, quarter and eighth. `G4 half + quarter` is two notes with a tie.
A note that crosses a bar line gets its tie by itself.

| Kind | What it does | What it needs |
| --- | --- | --- |
| `tell` | Explains something | |
| `explore` | Has a note to move freely | |
| `choose` | Asks a question with a few answers | `choices`, `answer`, `hint`, `praise` |
| `press` | Asks to press the piano keys of all the notes, in order, or in any order for two that line up | `piano`, `praise` |
| `place` | Asks to put the last note on a letter | `goal` (the letter), `praise` |
| `swap` | Asks to swap all the rests for notes | `bars`, `praise` |

These are optional:

- `bars`: 1 or 2. Shows bars with their time signature, and rests in the places without notes. Without it, the staff is
  only lines and notes.
- `meter`: the time signature: `4/4`, `3/4` or `2/4`. Without it, bars are in 4/4.
- `clef`: `treble`, `bass`, or `both` for the two staves of a piano. Without it, there is a treble clef. With `both`, a
  note goes on the staff for its pitch, and middle C on the top one.
- `left`: with `clef: both`, the notes of the bottom staff, at the same time as the `notes`, which then all go on the top one.
  Use a `rest` where a staff waits.
- `piano`: the first and the last white key of a piano to go with the staff, such as `[C4, C5]`. It can have 5 to 15 white
  keys. The keys of the notes stand out, unless they are the question. In an `explore`, the keys move the note.
  Black ones only do when it starts with a sharp or a flat, which is also how they are written. In a
  `place`, the key of the `goal` has a question mark.
- `keys`: puts letters on the piano's keys: `all` for the white ones, or a list such as `[C4, F#4, Gb4]`.
- `staff: false`: only shows the piano. For `tell`, `choose` and `press`. In a `press`, any key with the right letter will
  do.
- `ledger: true`: leaves room for ledger lines when none of the notes need them, so notes can also be dragged there.
- `count: true`: counts the beats below the staff, instead of the letters. It counts through each bar, or through each
  note when there are no `bars`. In a `choose`, the numbers wait for the answer. `count: halves` also puts an & halfway through each beat.
- `key signature`: the major key whose sharps or flats go next to the clef, such as `D` or `Bb`. Write the notes as they
  sound, so `F#4` in D. The staff leaves out the signs that aren't needed, and puts a natural in front of `F4`. A note
  that moves takes its sharp or flat from the key signature. Not for a `swap`.
- `steps: true`: writes W for a whole step or H for a half step between each two notes, above the staff.
- `label`: puts letters at the end of the staff, for its `lines`, its `spaces`, `all`, or a list such as `[G4, B4]`.
- `light`: lights up lines and spaces, chosen the same way. `clef`, `treble clef` and `bass clef` light up the sign at the
  start, and `sharp`, `flat` and `natural` those in front of notes, also in a list: `[clef, G4]`. So does `key signature`.
- `letters: false`: leaves out the letters below the notes, for `tell` and `choose`, and on the piano keys of the notes,
  also for `press`. Those from `keys` stay.
- `secret`: which notes a `choose` is about, so nothing gives their letters away: `all` (unless you say otherwise),
  `last` or `none`, or those on the bottom staff (`left`) or the top one (`right`) when both play. With `none`, the letters below the notes are there from the start. With `meter`, the question is about
  the time signature, which is a question mark until the answer.
- `boxes`: which lengths there are to choose from, for a `swap`: `[half, quarter, eighth]`. Without it, there are whole,
  half and quarter notes.
- `use`: how many notes to add, for a `swap`. Without it, any number will do.
- `goal`: for a `place`, a letter accepts every line and space with that letter, and a note such as `C4` only that one.
  With a `piano`, it has to be a note. A note with a sharp or a flat keeps it, so its goal has the same: `F#4`. For a `swap`, the letter that the added notes should be on. Best with one bar,
  because it makes the staff narrower on phones.

`clef` can also go above the parts, for all of a lesson. `signature: true` goes there too, and shows 4/4 in all of a lesson, also where there are no bars.

To add a lesson, write its file and add its name to a chapter in `learn.yaml`. The tests go through the lessons on several screen
sizes, and check that the answers about letters and beats are right, and that every rest can be swapped.

On a computer, the letter and number keys answer and Enter goes on. Finished lessons are remembered on the device.

## Tutorial

`Vignette` lists the animations: changing a pitch, adding a note, moving one, and for lessons, swapping a
rest for a note and taking a note off. Each plays on a small staff of its own,
which is the real one without sound. `Tutorial.show` takes the ones a page needs, in order, and skips those the device
has seen. The free staff asks for the first three when it opens. A lesson asks for the first one when it gets to a note
that moves, and for the last two when it gets to a rest to swap.

To see them again, remove `staff-board.tutorial` from the page's local storage. `staff-board.done` has the finished
lessons.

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
