import '../services/native_bridge.dart';

/// What went wrong and what to do about it, in the user's terms.
String messageFor(NativeFailure failure) => switch (failure.code) {
  'NO_SPACE' => 'Not enough free storage. Free up some space and try again.',
  'SOURCE_GONE' => 'This status has expired and is no longer on your phone.',
  'PERMISSION_LOST' => 'Folder access was removed. Choose the folder again in Settings.',
  'WRITE_FAILED' => 'The file could not be saved or changed. Try again.',
  'UNREADABLE' => 'This file is damaged or not supported.',
  'WRONG_FOLDER' =>
    'That folder does not hold WhatsApp statuses. Choose the .Statuses folder, or the WhatsApp folder that contains it.',
  'WRONG_ACCOUNT' => 'That folder belongs to the other WhatsApp app. Go back and pick the matching one.',
  'PICKER_UNAVAILABLE' =>
    'The Files app on this phone is missing or turned off. Turn it on in Android settings, then try again.',
  'BUSY' => 'The folder picker is already open.',
  'NO_APP' => 'No app on this phone can open that.',
  _ => 'Something went wrong. Try again.',
};
