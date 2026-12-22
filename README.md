# romanillos

A new Flutter project.

## TL;DR;

In a linux terminal:

```bash
flutter emulators --launch test_pixel
flutter run
```

## Development

- Flutter 3.50.3 stable (Dart 3.14) with JDK 17 (`flutter config --jdk-dir`).
- Android: Gradle 9.5, AGP 9.3.1, Kotlin 2.4.20, compile/target SDK 36,
  min SDK 24. The build scripts follow the Flutter app template (Kotlin DSL).
- iOS: deployment target 15.0, plugins through Swift Package Manager (no
  CocoaPods, no Podfile): `youtube_player` supports nothing else, and
  `pubspec.yaml` turns the feature on for this project. Flutter generates the
  plugins package in `ios/Flutter/ephemeral/` on each build.
- Location: the video page asks for the location permission once per session
  to show the user on the map. Without it, `google_maps_flutter_android` logs
  "Cannot enable MyLocation layer..." when a map opens; that is expected.
- Data: the videos and their comments come from the JSON:API server
  ([mr-server](https://github.com/Romanillos-Hub/mr-server), contract in its
  `api/openapi/video.yaml` and `comment.yaml`), by default at
  `https://api.romanillos.net`. To use a local server from the Android
  emulator:
  `flutter run --dart-define=API_URL=http://10.0.2.2:8080`.
  The client is in `lib/backend/`.
- Comments are sent without an account and show up once reviewed. The server
  takes a few a minute from one address; the form says how long to wait.
- Tests: `flutter test`. They fake the server (`test/support/api.dart`), so
  they need no network.
- The Google Maps keys are not in git. Copy each `.example` file without the
  suffix and set the key: `android/secrets.properties`,
  `ios/Flutter/Secrets.xcconfig` and `web/maps_key.js`. Without them the app
  builds, but the map stays empty.
- There is no Firestore and no generated code: `flutter pub get` is enough.

### Getting started continued:

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://flutter.dev/docs/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://flutter.dev/docs/cookbook)

For help getting started with Flutter, view our
[online documentation](https://flutter.dev/docs), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
