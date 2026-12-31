/// The words on the home page that aren't jobs or links.
///
/// Strings marked "rich" support the inline markup in `rich_text.dart`:
/// `[label](url)`, `*emphasis*` and `` `code` ``.
library;

const siteName = 'Eric Windmill';
const siteUrl = 'https://ericwindmill.com';
const siteDescription =
    'Eric Windmill is a developer relations engineer at Google, and the author of Flutter in Action.';
const githubUrl = 'https://github.com/ericwindmill';
const bookUrl = 'https://www.manning.com/books/flutter-in-action';

const writingTitle = 'Writing and talks';

/// Rich.
const String bio =
    '''
I'm a developer relations engineer at Google. I've primarily worked on Dart and 
Flutter, and more recently agentic dev tools. I wrote 
the first published book about Flutter, [*Flutter in Action*]($bookUrl). \n\n

I live in San Francsico; I've rotated between here, Portland and New York 
every ~2 years of my adult life (but no more!). I like to read novels about 
the human condition and ever since I can remember, I've devoured music.
''';
