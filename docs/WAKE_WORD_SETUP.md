# JARVIS Wake Word Setup

## Engine
JARVIS uses `wake_word_flutter` with an openWakeWord-compatible **Hey Jarvis** classifier. Detection runs on-device after the model is downloaded. No Picovoice account, AccessKey, or paid API is required.

## First-time setup
1. Install the JARVIS APK and grant microphone permission.
2. Tap **SET UP “JARVIS” WAKE WORD** once while the app is open.
3. On first setup, the app downloads `hey_jarvis_v0.1.tflite` from the official openWakeWord GitHub release and stores it in app-private storage.
4. After the model loads, the phone listens locally for **“Hey Jarvis”**. Say the full phrase “Hey Jarvis” rather than only “Jarvis”.

The model URL is:
https://github.com/dscripka/openWakeWord/releases/download/v0.5.1/hey_jarvis_v0.1.tflite

## Privacy and licensing
- Wake-word audio processing is local; the microphone audio is not uploaded by this detector.
- Internet is needed only for the first model download (or if the saved model is deleted).
- The openWakeWord pre-trained Hey Jarvis model is licensed for non-commercial use (CC BY-NC-SA 4.0). Review the upstream license before distributing JARVIS commercially.
- The Flutter plugin includes its own shared feature-extraction models; see its licensing notes before commercial distribution.

## Android behavior and limitations
- Microphone permission must be granted.
- This first integration runs while the JARVIS app process is active. Background listening still requires a dedicated Android microphone foreground service and a persistent notification.
- Android may stop microphone listening after force-stop, and battery optimization can affect reliability.
- Do not report wake-word detection as verified until the APK is built and tested on a physical Android device.
