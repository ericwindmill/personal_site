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
Flutter, and more recently agentic development tooling. I enjoy writing, and wrote 
the first published book about Flutter, [*Flutter in Action*]($bookUrl). I’ve been 
shipping Flutter since before its 1.0 release. These days I mostly work on evals 
for coding agents that write Flutter apps. 

Outside work, I read books that fill me with existential dread, 
I've rotated between San Francisco, Portland and New York every ~2 years (but no more!), 
and ever since I can remember, I've devoured music.
    
''';
