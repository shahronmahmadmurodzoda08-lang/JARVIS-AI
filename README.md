# JARVIS AI

A Tajik-first voice assistant for Android, with a Flutter interface and modular local device tools.

## Current development status

- Flutter chat interface and local command parser.
- Tajik Cyrillic wake-word aliases in the local intent parser: `JARVIS`, `Ҷарвис`, `Джарвис`.
- Opt-in Android foreground wake-word service, an 8-second command window, offline Tajik ASR handoff, and agent/TTS response wiring are implemented but still require CI and physical-device validation.
- First offline Tajik speech-to-text implementation added with sherpa-onnx and the alphacep Zipformer2 model; CI and physical-device validation are pending.
- Tajik ASR model is downloaded only after user confirmation (about 264 MB); it is not bundled in the APK.
- GestureOS hand-control module is integrated as an optional, permission-backed Android feature.
- Voice commands can open the allow-listed Telegram, WhatsApp, YouTube, Chrome, and Instagram apps; other app launches are not yet supported.
- Online AI chat uses the hosted JARVIS backend with a server-side Gemini API key; the key is never bundled in the APK. A free-tier key must be configured in the Render service environment before online chat can answer.
- Relevant saved notes remain on the phone and are sent only as temporary context with matching chat requests. The backend keeps a bounded recent conversation history per app session on its free, ephemeral instance.
- Offline device commands such as battery, volume, settings, and the allow-listed app launcher run locally without an AI server.

## Build Android APK

The repository uses GitHub Actions. Open the Actions tab, select the latest **Build JARVIS AI** run, and download the `jarvis-ai-android-apk` artifact after the Android job succeeds.

## Tajik voice setup

1. Install the APK and open JARVIS.
2. Keep the language set to **Тоҷикӣ**.
3. Tap the microphone.
4. Confirm the one-time download of the Tajik speech model.
5. Wait for the model to finish downloading, then speak.
6. Review the recognized text before sending it to the assistant.

The push-to-talk path and hands-free path both use local Tajik ASR after the model is downloaded. To enable hands-free mode, tap the hearing icon in the home screen and accept the microphone/notification permissions and model download. The English wake-word model archive is about 17.6 MB; the Tajik ASR model is about 264 MB. While enabled, Android shows a persistent foreground-service notification with a Stop button. After hearing “Jarvis”, the service captures an 8-second command window, transcribes locally, and passes the text to the JARVIS agent. Ambient audio is not uploaded; if no local device tool matches, only the recognized transcript plus up to five relevant phone-local notes are sent to the configured JARVIS HTTPS backend. The wake model is English-only and uses the GigaSpeech model/token configuration adapted from judejulius/jarvis (MIT). Tajik-accented wake-word accuracy is not yet verified. Tajik TTS quality depends on the Android system voice installed on the device and is not yet certified as native-quality.

## Important limitations

- Upstream model benchmark figures are not JARVIS device-test results.
- The APK must pass CI and then be tested on a physical Android phone. Always-on listening has not yet been verified on the target Redmi device; battery management, screen-off behavior, and Tajik-accent wake-word accuracy need field testing.
- Device actions must be implemented as registered tools and must request confirmation for sensitive operations.
- Online AI requires `JARVIS_GEMINI_API_KEY` in Render → Environment. Never place the key in Flutter source code or share it in chat. Gemini free-tier usage and availability are subject to Google's current limits and policies.
- Render's free web service sleeps after inactivity and uses ephemeral storage; cold starts can take about a minute and server-side conversation history is not permanent.
- GestureOS requires camera permission and optional Accessibility permission enabled by the user.

## Documentation

- [Tajik voice engine](docs/TAJIK_VOICE_ENGINE.md)
- [Third-party notices](docs/THIRD_PARTY_NOTICES.md)
- [GestureOS module](android/gestureos/README.md)
