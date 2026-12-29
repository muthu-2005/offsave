# Test report: Offsave 1.0.0

Date: 29 December 2026

## Not tested yet

- **No physical phone.** None was connected. All device testing was on emulators.
- **No real WhatsApp.** Sample images and videos were placed in WhatsApp's folder paths. "Open WhatsApp" and the "Installed" label were not tested.
- **Android 10, 11, 12, 14 and 15** were not run.
- **Phone makers' own file pickers** (Samsung, Xiaomi, Oppo, Vivo and others) may behave differently from the emulator's.

## Emulator results

Release APK. Android 16 (API 36) unless noted. Most rows ran on builds made just before the final one; the changes after them were the setup-screen help section and wording.

| Check | Result |
| --- | --- |
| First-run permission flow; picker opens directly at `.Statuses` | Pass |
| Choosing the containing folder instead (Android 13, API 33) | Pass |
| Personal and Business folders listed separately | Pass |
| Images and videos listed; other files ignored | Pass |
| Damaged image shows a placeholder | Pass |
| Image preview, video playback | Pass |
| Single save, batch save | Pass; checksums match the originals |
| Duplicate prevention | Pass; 7 selected, 6 saved, 1 reported as already there |
| Files in `Downloads/Offsave` with original names | Pass |
| Originals left in place after save and delete | Pass |
| Saved tab: preview, share sheet, open with, delete with confirmation | Pass; sending to another app was not completed |
| Unrelated folder and the other edition's folder rejected | Pass |
| Multi-file save, share sheet and delete (Android 13) | Pass |
| Access revoked in Android settings, then reconnected | Pass |
| Status folder missing, then back | Pass |
| Android kills the app while the picker is open | Pass |
| Not enough storage | Pass; clear message, no partial file |
| Airplane mode: list, play, save | Pass |
| Folder access kept after an app update | Pass |

Not exercised on a device: pinch and double-tap zoom, and stopping a batch part-way.

## Automated tests

- 18 Dart tests: state, saving, error handling, main screen flows, small screen with large text. These use a stand-in for Android.
- 9 Kotlin tests: folder matching, file types, content comparison.
- `flutter analyze`: no issues.

## Checklist for a real phone

1. Install the release APK and view a few statuses in WhatsApp.
2. Open Offsave, choose the folder, and check the statuses appear.
3. Save one image, one video and a batch. Find them in Downloads/Offsave.
4. Repeat for WhatsApp Business.
5. Turn on airplane mode and save another.
6. Remove access under Android Settings > Apps > Offsave > Storage > Clear access, and reconnect.
