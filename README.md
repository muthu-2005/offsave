# Offsave

**No Internet. Just Save.** An offline Android app that saves WhatsApp and WhatsApp Business statuses you have already viewed to `Downloads/Offsave`.

Offsave is independent and is not affiliated with or endorsed by WhatsApp.

- Android 10 (API 29) or later
- Package ID `com.offsave`
- No permissions, backend, account, analytics or ads

## Layout

```
lib/
  main.dart, app.dart     startup, splash and setup routing
  models/                 plain data types
  services/               native bridge, app state, selection state
  repositories/           statuses, saved files, previews, settings
  screens/  widgets/      UI
  theme/    utils/        styling, formatting, error wording
android/app/src/main/kotlin/com/offsave/
  MainActivity.kt         hosts Flutter, forwards folder-picker results
  OffsaveChannel.kt       MethodChannel handlers and threading
  StatusPaths.kt          works out the status folder from any granted folder
  SafStatusStore.kt       folder grants and status listing (SAF)
  SavedMediaStore.kt      saving, duplicate check, delete (MediaStore)
  MediaInspector.kt       thumbnails and metadata
branding/                 icon source (SVG) and 512 px PNG
docs/                     build steps, permissions, test report
```

See [docs/BUILD.md](docs/BUILD.md), [docs/PERMISSIONS.md](docs/PERMISSIONS.md) and [docs/TESTING.md](docs/TESTING.md).
