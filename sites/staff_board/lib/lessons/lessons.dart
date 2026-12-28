import 'lesson.dart';

/// Every lesson, in order.
///
/// Notes are steps up from the bottom line of the staff: 0 is on that line, 1 is in the space above it, and 8 is on the
/// top line. That makes the lines E G B D F and the spaces F A C E.
const lessons = [_upAndDown, _spaces, _lines];

const _upAndDown = Lesson(
  id: 'up-and-down',
  title: 'Up and down',
  about: 'What a staff is, and where letters come from',
  parts: [
    Tell(
      'This is a staff: five lines, with four spaces between them. Every note sits on a line or in a space.',
      [2, 5],
      lit: {0, 2, 4, 6, 8},
      hasLetters: false,
    ),
    Tell(
      'The higher a note sits, the higher it sounds. Press Play and hear them climb.',
      [0, 2, 4, 6, 8],
      hasLetters: false,
    ),
    Explore('Now you try. Drag the note up and down, and listen.', [3]),
    Choose(
      'Which of these two notes sounds higher?',
      [6, 1],
      asked: {},
      hasLetters: false,
      choices: ['The first', 'The second'],
      answer: 'The first',
      hint: 'Not that one. Look for the note that sits higher on the staff.',
      praise: 'Yes! It sits higher, so it sounds higher.',
    ),
    Tell(
      'Notes are named with seven letters, from A to G. Each place up, line or space, is the next letter.',
      [3, 4, 5, 6, 7, 8, 9],
    ),
    Tell('After G, the letters start over at A. So the same letter comes back higher up: both of these are E.', [0, 7]),
    Choose(
      'The first note is C. What is the one right above it?',
      [5, 6],
      asked: {1},
      choices: ['B', 'D', 'E'],
      answer: 'D',
      hint: 'Not quite. One place up is the next letter of the alphabet.',
      praise: 'Yes! One place up from C is D.',
    ),
    Choose(
      'The first note is G. What is the one right above it?',
      [2, 3],
      asked: {1},
      choices: ['F', 'H', 'A'],
      answer: 'A',
      hint: 'Not quite. G is the last letter, so the next one starts over.',
      praise: 'Yes! After G comes A again.',
    ),
    Place(
      'The first note is B. Drag the second one to C, then press Check.',
      [4, 1],
      letter: 'C',
      praise: 'Yes! C is one place up from B.',
    ),
  ],
  ending: Tell('You know how the staff works! Next comes a word that helps you read the spaces.', [1, 3, 5, 7]),
);

const _faceHint = 'Not quite. Start at the bottom space and spell F, A, C, E until you get to the note.';

const _spaces = Lesson(
  id: 'spaces',
  title: 'Notes in the spaces',
  about: 'One word to remember all four',
  parts: [
    Tell(
      'From the bottom up, the notes in the spaces spell a word: F, A, C, E. Face!',
      [1, 3, 5, 7],
      lit: {1, 3, 5, 7},
    ),
    Choose(
      'What is this note?',
      [1],
      choices: ['F', 'A', 'C', 'E'],
      answer: 'F',
      hint: _faceHint,
      praise: 'Yes! F is in the bottom space, where the word starts.',
    ),
    Choose(
      'And this one?',
      [5],
      choices: ['F', 'A', 'C', 'E'],
      answer: 'C',
      hint: _faceHint,
      praise: 'Yes! C is in the third space.',
    ),
    Choose(
      'What about this one?',
      [7],
      choices: ['F', 'A', 'C', 'E'],
      answer: 'E',
      hint: _faceHint,
      praise: 'Yes! E is in the top space, where the word ends.',
    ),
    Place(
      'Now the other way around. Drag the note to A, then press Check.',
      [6],
      letter: 'A',
      praise: 'Yes! A is in the second space.',
    ),
    Place('Drag this one to C.', [2], letter: 'C', praise: 'Yes! C is in the third space.'),
    Choose(
      'These four spell another word. Which one?',
      [5, 3, 1, 7],
      asked: {0, 1, 2, 3},
      choices: ['Face', 'Cafe', 'Fade'],
      answer: 'Cafe',
      hint: 'Not quite. Name one note at a time, starting with the first.',
      praise: 'Yes! C, A, F, E. You just read a word in music.',
    ),
  ],
  ending: Tell('That’s all four spaces! Next come the notes on the lines.', [1, 3, 5, 7]),
);

const _birdHint = 'Not quite. Start at the bottom line: Every Good Bird Does Fly.';
const _allLetters = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
const _mixedHint = 'Not quite. For a space, spell F, A, C, E. For a line, Every Good Bird Does Fly.';

const _lines = Lesson(
  id: 'lines',
  title: 'Notes on the lines',
  about: 'The other five, and then all of them together',
  parts: [
    Tell(
      'From the bottom up, the lines are E, G, B, D, F. To remember them: Every Good Bird Does Fly.',
      [0, 2, 4, 6, 8],
      lit: {0, 2, 4, 6, 8},
    ),
    Tell(
      'The big sign at the start helps too. It’s a treble clef, and its curl wraps around the line for G.',
      [2],
      lit: {2},
    ),
    Choose(
      'What is this note?',
      [2],
      choices: ['E', 'G', 'B', 'D', 'F'],
      answer: 'G',
      hint: _birdHint,
      praise: 'Yes! G is on the second line, where the clef curls.',
    ),
    Choose(
      'And this one?',
      [4],
      choices: ['E', 'G', 'B', 'D', 'F'],
      answer: 'B',
      hint: _birdHint,
      praise: 'Yes! B is on the middle line.',
    ),
    Place('Drag the note to D, then press Check.', [2], letter: 'D', praise: 'Yes! That’s a D.'),
    Tell('Now lines and spaces together. Listen to all of them, from E up to F.', [0, 1, 2, 3, 4, 5, 6, 7, 8]),
    Choose(
      'What is this note?',
      [3],
      choices: _allLetters,
      answer: 'A',
      hint: _mixedHint,
      praise: 'Yes! A is in the second space.',
    ),
    Choose(
      'And this one?',
      [8],
      choices: _allLetters,
      answer: 'F',
      hint: _mixedHint,
      praise: 'Yes! F is on the top line.',
    ),
    Place('Drag the note to G.', [6], letter: 'G', praise: 'Yes! That’s a G.'),
    Choose(
      'Last one. Which word is this?',
      [5, 3, 4, 4, 3, 2, 0],
      asked: {0, 1, 2, 3, 4, 5, 6},
      choices: ['Baggage', 'Cabbage'],
      answer: 'Cabbage',
      hint: 'Not quite. The first note is in the third space.',
      praise: 'Yes! Seven notes, and you read them all.',
    ),
  ],
  ending: Tell('You can name every note on the staff!', [0, 1, 2, 3, 4, 5, 6, 7, 8]),
);
