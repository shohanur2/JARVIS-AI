# JARVIS Wake Word Setup

## Engine
The Android app will use Picovoice Porcupine for local/offline wake-word detection.

## Required credentials and model
1. Create a free account at https://console.picovoice.ai/.
2. Copy the Picovoice AccessKey. Treat it as a secret; never commit it to this repository.
3. Open Porcupine in the Picovoice Console and create a custom keyword named **Jarvis** for Android.
4. Download the Android `.ppn` keyword model.

## GitHub Actions secret
Add a repository Actions secret named `PICOVOICE_ACCESS_KEY` containing the AccessKey. The CI workflow can then inject it as a Dart compile-time define without placing it in source code.

## Android behavior and limitations
- Wake-word detection is intended to run locally on-device.
- Android microphone permission must be granted.
- Reliable background listening requires a microphone foreground service and a persistent notification. Android may still stop the service after force-stop, and battery optimization can affect reliability.
- The custom `.ppn` file must be included in the app build before actual Jarvis detection can work.
- Do not report wake-word detection as active until the real model and AccessKey have been configured and tested on a physical Android device.
