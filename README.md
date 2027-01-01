<div align="center">

<img src="macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png" width="180" alt="">

# Monthie

Cross-platform calendar app, built with Flutter.

[![Release](https://img.shields.io/github/v/release/IRefactoredThat/Monthie?label=release&color=6A5CE0)](https://github.com/IRefactoredThat/Monthie/releases/latest)
[![Lines of code](https://img.shields.io/endpoint?url=https%3A%2F%2Fghloc.vercel.app%2Fapi%2FIRefactoredThat%2FMonthie%2Fbadge%3Ffilter%3D.dart%2524&label=lines%20of%20code&color=6A5CE0)](https://ghloc.vercel.app/IRefactoredThat/Monthie?filter=.dart%24)

</div>

## Installation

Download the file for your system from the
[releases page](https://github.com/IRefactoredThat/Monthie/releases).

### Android

There is an `.apk` for each type of processor. Almost all phones need the one that ends in
`arm64-v8a`. If it doesn't install, your phone is probably older and needs `armeabi-v7a`. The
`x86_64` one is for emulators and some Chromebooks.

1. Open the `.apk` on your phone.
2. If Android asks, allow your browser or file manager to install apps.
3. Tap **Install**.

### Linux

Needs GTK 3 and a system at least as new as Ubuntu 22.04.

1. Extract the `.tar.gz`.
2. Start `monthie` in the extracted folder. Keep the files next to it, as the app needs them.

Reminders also appear while the app is closed. They need systemd, which most distributions
have. If you move the folder, start the app once from its new place.

### Windows

1. Extract the `.zip`.
2. Start `monthie.exe` in the `Monthie` folder. Keep the files next to it, as the app needs them.
3. If Windows shows a warning, click **More info → Run anyway**. It appears because the app isn't
   signed.

### macOS

The macOS version is experimental. It isn't notarized by Apple, so macOS blocks it the first time:

1. Open the `.dmg` and drag Monthie into Applications.
2. Open Monthie, and close the message that it was blocked.
3. In **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
4. Confirm with your password.

You may have to do this again after an update.

### iPhone

Not available yet.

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

## Releasing

For example, to release version `0.2.0`:

1. Describe the changes in `.github/release-notes/0.2.0.md`. Each version has its own file, named
   after it.
2. Set `version` in `pubspec.yaml` to `0.2.0+2`. The number after the `+` goes up by one with each
   release, as Android uses it to recognize updates.
3. Commit and push to `main`.

GitHub then builds the app for all platforms. If none of them fails, it tags the commit and publishes
the release. Other pushes only build the app.

## License

[MIT](LICENSE)
