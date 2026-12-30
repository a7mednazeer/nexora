# NEXORA: Sprints 01 to 11

1. `flutter create --org com.nexora --project-name nexora nexora` (skip if done)
2. Unzip these files into that folder, replacing existing ones.
3. `flutterfire configure` (creates `lib/firebase_options.dart`)
4. Firebase console: enable Email/Password and Google sign-in, create a
   Firestore database, and publish `firestore.rules` (republish after each sprint).
5. Google sign-in: add your SHA-1 and SHA-256 fingerprints for Android, then
   download the config again. For iOS, add the URL scheme from the Firebase
   iOS setup instructions.
6. `flutter pub get && flutter gen-l10n`
7. `flutter analyze && flutter test`, then `flutter run`

Not included yet: profile editing, App Check, security rules tests.

## Movies

Create a TMDb account, copy the API Read Access Token, and run:

    flutter run --dart-define=TMDB_TOKEN=your_token

The token is compiled into the app, so move these calls behind a Cloud
Function before release. Add the TMDB logo required by its attribution terms.
For Android release builds, confirm `android/app/src/main/AndroidManifest.xml`
declares the `INTERNET` permission.

## News

Get a key at gnews.io/register and add `--dart-define=GNEWS_KEY=your_key` to
`flutter run`. The free plan is limited (delayed articles, daily quota); check
its usage terms before releasing. The key is compiled into the app, so move
these calls behind a Cloud Function before release.

## Marketplace

Add documents to a `products` collection in the Firebase console:
`name` (string), `priceMinor` (number, 1999 means 19.99 USD), `currency`
(e.g. `USD`), `stock` (number), and optionally `description`, `category`
and `imageUrl` (https). Checkout and payments are not built.

## Check the code without installing Flutter

Push these files to a GitHub repository (include the hidden `.github` folder),
then open the Actions tab. The CI workflow runs analysis and tests.
