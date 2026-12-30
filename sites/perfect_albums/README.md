# Perfect Albums

Eric's all-time best-of list, a static [Jaspr](https://jaspr.site) app.

- `albums/` and `artists.yaml`: the list. See [albums/README.md](albums/README.md) for how to add one.
- `web/covers/`: the covers.
- `tool/small_covers.dart`: makes the smaller copies the wall loads. The deploy runs it, so there's nothing to do when
  adding a cover. Without the copies, the wall loads the full covers.
- `lib/content/site.dart`: the words that aren't about one album.
- `lib/pages/` and `lib/components/`: the home page (reviews), the wall and the album pages, with their styles next to them. Colors and fonts are in `lib/theme.dart`.
- `tool/feed.dart`: makes the RSS feed. The deploy runs this too.
- `web/arrive.js`: the second half of the star wipe from ericwindmill.com.

## Run it

    dart pub get
    dart run jaspr_cli:jaspr serve

Then open http://localhost:8080. Add `#star` to the address to see the star wipe.

## Deploy

`.github/workflows/perfect_albums.yaml` builds every pull request and deploys `main` to Firebase Hosting.

Roasts are saved in Cloud Firestore, in the `roasts` collection. `firestore.rules` lets anyone add one and nobody read
them, except in the Firebase console. The workflow doesn't deploy the rules, so after changing them run:

    firebase deploy --only firestore:rules --project ericwindmill-site
