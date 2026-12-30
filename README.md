# Monthie

Cross-platform calendar app, built with Flutter.

## Development

Install [Flutter](https://docs.flutter.dev/get-started/install), then:

```sh
flutter pub get
flutter run
```

Run this once after cloning, so that Dart files are formatted before each commit and packages are
checked before each push:

```sh
git config core.hooksPath .githooks
```

Check your changes with:

```sh
flutter analyze
flutter test
```

## Android release

Releases are signed with a key that is not in this repository. Describe it in
`android/key.properties`, which Git ignores:

```properties
storeFile=/absolute/path/to/monthie.jks
storePassword=...
keyAlias=monthie
keyPassword=...
```

Then build with:

```sh
flutter build apk --release
```

## License

[MIT](LICENSE)
