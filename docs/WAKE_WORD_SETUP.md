# JARVIS Wake Word Setup

## Engine
JARVIS uses `wake_word_flutter` with the supplied single-word **Jarvis** openWakeWord-compatible TFLite classifier. Detection runs locally on the device; the keyword model is bundled in the APK and is not downloaded at runtime.

## First-time setup
1. Install the JARVIS APK and grant microphone permission.
2. Open JARVIS. After voice initialization and permission approval, it automatically starts listening for **“Jarvis”**.
3. Say “Jarvis”; when detected, JARVIS starts capturing your command.

The bundled model is:
`assets/wakewords/Jarvis_20260313_215039.tflite`

## Android behavior and limitations
- The detector uses the app process and is started automatically while the app is open.
- This integration does not yet provide a microphone foreground service. Screen-off/background listening is therefore not guaranteed and is a separate Android service integration.
- Android may stop microphone listening due to battery optimization; force-stop always stops the app.
- Do not report wake-word detection as verified until the APK is built and tested on a physical Android device.
