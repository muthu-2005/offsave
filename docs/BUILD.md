# Building Offsave

Built with Flutter 3.41.6, Dart 3.11.4, Android SDK 36 and the JDK bundled with Android Studio (21).

```
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

APKs are written to `build/app/outputs/flutter-apk/`.

Kotlin unit tests, from `android/` with `JAVA_HOME` set to a JDK 17 or later:

```
gradlew :app:testDebugUnitTest
```

Install on a connected phone: `adb install -r build/app/outputs/flutter-apk/app-release.apk`

## Release signing

`android/key.properties` points to `android/offsave-release.jks` and holds its password. Both are git-ignored.

**Back up both files somewhere safe.** Android only accepts an update signed with the same key. If the key is lost, people must uninstall Offsave before installing a new version.

If `key.properties` is missing, the release build falls back to the debug key. Do not publish that build.

## New versions

Raise `version:` in `pubspec.yaml`, for example `1.0.1+2`. The number after `+` must increase every time.
