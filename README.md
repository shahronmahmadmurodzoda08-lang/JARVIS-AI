# JARVIS AI

A Tajik-first voice assistant for Android, with a Flutter interface and modular local device tools.

## Current development status

- Flutter chat interface and local command parser.
- Tajik Cyrillic wake-word aliases: `JARVIS`, `Ҷарвис`, `Джарвис`.
- First offline Tajik speech-to-text implementation added with sherpa-onnx and the alphacep Zipformer2 model; CI and physical-device validation are pending.
- Tajik ASR model is downloaded only after user confirmation (about 264 MB); it is not bundled in the APK.
- GestureOS hand-control module is integrated as an optional, permission-backed Android feature.
- AI conversation currently requires the configured Ollama endpoint; local device commands do not require that AI endpoint when their tools are available.

## Build Android APK

The repository uses GitHub Actions. Open the Actions tab, select the latest **Build JARVIS AI** run, and download the `jarvis-ai-android-apk` artifact after the Android job succeeds.

## Tajik voice setup

1. Install the APK and open JARVIS.
2. Keep the language set to **Тоҷикӣ**.
3. Tap the microphone.
4. Confirm the one-time download of the Tajik speech model.
5. Wait for the model to finish downloading, then speak.
6. Review the recognized text before sending it to the assistant.

The model runs locally after download. The current speech interface is push-to-talk; it does not listen continuously in the background. Tajik TTS quality depends on the Android system voice installed on the device and is not yet certified as native-quality.

## Important limitations

- Upstream model benchmark figures are not JARVIS device-test results.
- The APK must pass CI and then be tested on a physical Android phone.
- Device actions must be implemented as registered tools and must request confirmation for sensitive operations.
- GestureOS requires camera permission and optional Accessibility permission enabled by the user.

## Documentation

- [Tajik voice engine](docs/TAJIK_VOICE_ENGINE.md)
- [Third-party notices](docs/THIRD_PARTY_NOTICES.md)
- [GestureOS module](android/gestureos/README.md)
