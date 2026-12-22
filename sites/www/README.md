# ericwindmill.com

The main site and blog, a static [Jaspr](https://jaspr.site) app.

- `lib/content/`: the words. Bio in `site.dart`, jobs in `jobs.dart`, links and projects in `links.dart`.
- `posts/`: blog posts in Markdown. See [posts/README.md](posts/README.md).
- `lib/pages/` and `lib/components/`: the pages, with their styles next to them. Colors and fonts are in `lib/theme.dart`.

## Run it

    dart pub get
    dart run jaspr_cli:jaspr serve

Then open http://localhost:8080. `dart run jaspr_cli:jaspr build` writes the finished site to `build/jaspr/`.

## Deploy

`.github/workflows/www.yaml` builds every push and deploys `main` to Firebase Hosting.
