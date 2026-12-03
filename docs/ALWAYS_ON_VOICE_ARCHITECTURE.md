# Always-on JARVIS voice architecture

## Product requirement

JARVIS is a phone-wide voice assistant, not a chat-only app. The chat screen is a secondary interface for history, typed input, settings, and reviewing results. The primary interaction is hands-free speech from other apps.

## Target interaction

1. The user explicitly enables hands-free mode in JARVIS while the app is visible.
2. JARVIS requests microphone permission and explains that a foreground microphone service and persistent notification are required.
3. A small, local wake-word detector listens for the configured phrase (initial phrase: "Ҷарвис" / "Jarvis").
4. When detected, JARVIS updates its persistent notification and starts an 8-second command-capture window.
5. Tajik speech is transcribed locally with the existing sherpa-onnx Tajik Zipformer2 model.
6. The local intent router executes only supported local tools. If no local tool matches, the recognized transcript is sent to the configured Ollama endpoint; ambient audio remains on-device.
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

Use sherpa-onnx KeywordSpotter as the first candidate because it supports streaming, custom keyword phrases, and on-device inference. The selected upstream Zipformer KWS model is the English-only GigaSpeech 3.3M model used by the open-source Android project judejulius/jarvis. Its BPE keyword lines and score settings are adapted from that project's MIT-licensed VoiceInput.kt. It is not a Tajik-trained wake-word model; Tajik-accented pronunciation must be field-tested. The wake phrase must be tested with Tajik-accented pronunciation and different microphones before enabling it by default.

The existing 264 MB Tajik Zipformer2 model is an offline command-transcription model, not a wake-word detector. Do not run the full ASR model continuously for wake-word spotting; use a separate lightweight KWS model to reduce battery and CPU use.

## Implementation milestones

- [x] Add offline Tajik push-to-talk transcription.
- [x] Add Tajik wake-word spelling aliases to the local intent parser.
- [x] Add a lightweight streaming KWS model and verified keyword token file for "Jarvis".
- [x] Add the Android foreground microphone service and notification controls.
- [x] Connect wake-word detection to an 8-second command-capture session.
- [x] Connect the session to Tajik ASR, the local intent/agent pipeline, and system TTS responses.
- [ ] Add explicit confirmations for sensitive actions.
- [ ] Test on the target Redmi device with screen on/off, battery saver, other apps open, and OEM battery restrictions.
- [ ] Verify Android APK build in CI before distributing an APK.

## Current status

The branch now contains an opt-in Android foreground microphone service, local KWS, an 8-second Tajik command-capture window, offline Tajik ASR handoff, and routing of the transcript into the existing JARVIS agent. The agent can execute only the device tools already registered in the project; other questions go to the configured Ollama endpoint. Replies are passed to Android system TTS, whose Tajik voice availability depends on the installed speech engine. The 17.6 MB GigaSpeech KWS archive is SHA-256 verified. The model supports English only; the configured BPE spelling of "Jarvis" must be tested with Tajik-accented speech. This code has not yet passed CI or physical-device testing.
