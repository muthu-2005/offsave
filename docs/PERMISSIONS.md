# Permissions and access

The release app requests **no Android permissions**. `INTERNET`, `ACCESS_NETWORK_STATE` and `WAKE_LOCK` are stripped in the manifest in case a library adds them, so the release app cannot open a network connection. Debug builds include `INTERNET` because Flutter's development tools need it.

Androidx adds one entry, `com.offsave.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. It is private to the app and grants nothing.

| Need | How it is met |
| --- | --- |
| Read statuses | The user picks a folder in Android's own picker (SAF). Offsave keeps read-only access to that folder. |
| Write to `Downloads/Offsave` | MediaStore lets an app create files there without permission on Android 10+. This is why Android 10 is the minimum. |
| List, share and delete saved copies | An app always has access to the MediaStore files it created. |
| Know if WhatsApp is installed | `<queries>` entries for the two WhatsApp package names. |

`MANAGE_EXTERNAL_STORAGE` is not used.

## Folders that work

- `Android/media/com.whatsapp/WhatsApp/Media/.Statuses`
- `Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses`
- Any folder above those, such as `Android/media/com.whatsapp`. Offsave finds the hidden folder inside it.
- The older `WhatsApp/Media/.Statuses` location
- Any other folder named `.Statuses`, for cloned apps

Other folders are rejected and no access is kept.

## Limits set by Android

- **Offsave cannot fetch a status.** WhatsApp must have loaded it first, and Offsave stops seeing it when WhatsApp removes it.
- **`.Statuses` is hidden.** Offsave asks the picker to open there directly. If a phone's picker ignores that, choose the visible folder that contains it.
- **After reinstalling,** Android treats earlier saves as another app's files. They stay in `Downloads/Offsave`, but Offsave can no longer list them, delete them or detect them as duplicates.
