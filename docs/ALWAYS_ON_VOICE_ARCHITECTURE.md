# Always-on JARVIS voice architecture

## Product requirement

JARVIS is a phone-wide voice assistant, not a chat-only app. The chat screen is a secondary interface for history, typed input, settings, and reviewing results. The primary interaction is hands-free speech from other apps.

## Target interaction

1. The user explicitly enables hands-free mode in JARVIS while the app is visible.
2. JARVIS requests microphone permission and explains that a foreground microphone service and persistent notification are required.
3. A small, local wake-word detector listens for the configured phrase (initial phrase: "Ҷарвис" / "Jarvis").
4. When detected, JARVIS plays a short acknowledgement and starts the command-capture window.
5. Tajik speech is transcribed locally with the existing sherpa-onnx Tajik Zipformer2 model.
6. The local intent router executes only supported, permissioned actions. General questions may be sent to the configured AI endpoint only when online mode is enabled.
7. Sensitive actions (calls, messages, changing security settings, location sharing, payments, deleting data) require an explicit confirmation step.
8. The assistant returns to wake-word standby after the conversation timeout or an explicit stop command.

## Android implementation constraints

- Use a foreground service with the `microphone` foreground-service type and the required foreground-service permissions.
- Start the microphone service only from a visible activity after the user has granted RECORD_AUDIO. Android 14+ enforces while-in-use microphone restrictions.
- Display a persistent notification with a clear Stop action while listening.
- Provide a visible in-app switch to disable listening immediately. Never hide microphone activity.
- Do not promise uninterrupted operation after force-stop, user revocation, OEM battery management, or system microphone privacy controls.
- Do not auto-start microphone listening on boot. The user must explicitly enable hands-free mode.
- Keep wake-word audio local; do not upload ambient audio.
- Respect Android audio focus and stop or pause listening during calls and other microphone-exclusive sessions.

## Wake-word model decision

Use sherpa-onnx KeywordSpotter as the first candidate because it supports streaming, custom keyword phrases, and on-device inference. The upstream GigaSpeech Zipformer KWS model is English-only; it is a small candidate for the spoken name "Jarvis", not a validated Tajik-language model. The wake phrase must be tested with Tajik-accented pronunciation and different microphones before enabling it by default.

The existing 264 MB Tajik Zipformer2 model is an offline command-transcription model, not a wake-word detector. Do not run the full ASR model continuously for wake-word spotting; use a separate lightweight KWS model to reduce battery and CPU use.

## Implementation milestones

- [x] Add offline Tajik push-to-talk transcription.
- [x] Add Tajik wake-word spelling aliases to the local intent parser.
- [x] Add a lightweight streaming KWS model and verified keyword token file for "Jarvis".
- [x] Add the Android foreground microphone service and notification controls.
- [ ] Connect wake-word detection to a short command-capture session.
- [ ] Connect the session to Tajik ASR, local intents, and spoken responses.
- [ ] Add explicit confirmations for sensitive actions.
- [ ] Test on the target Redmi device with screen on/off, battery saver, other apps open, and OEM battery restrictions.
- [ ] Verify Android APK build in CI before distributing an APK.

## Current status

The first implementation of the Android foreground wake-word service and local KWS engine is now in the branch. It downloads and verifies the 32.9 MB upstream archive, extracts only the required model files, and listens for the English phoneme sequence for "Jarvis". The KWS model is English/Chinese, not Tajik-trained; Tajik-accented recognition is unverified. The wake event is currently surfaced to the app/notification; automatic command capture, Tajik ASR handoff, spoken response, and device-action routing are not yet connected. The service must pass CI and physical-device testing before always-on operation can be claimed.
