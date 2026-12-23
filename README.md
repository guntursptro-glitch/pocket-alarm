# Pocket Alarm

Anti-theft pocket alarm built with Flutter (Dart). Tested on Android.

## How it works
1. Tap **AKTIFKAN** and put the phone in your pocket within 7 seconds.
2. If the light sensor detects light and the accelerometer detects movement, a 3-second countdown starts.
3. If the correct PIN is not entered, the alarm sounds.

## Packages
light, sensors_plus, audioplayers, wakelock_plus

## Limitations
- The app must stay open with the screen on.
- Detection is unreliable in dark places.
- The PIN is hardcoded (prototype).