# NEXORA: Sprints 01 to 04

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
