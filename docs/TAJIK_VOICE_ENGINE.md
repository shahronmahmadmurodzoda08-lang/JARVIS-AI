# Tajik-first Voice Engine

## Implemented first-stage speech recognition

JARVIS now has a dedicated Flutter voice engine using:

- **ASR runtime:** `sherpa_onnx` (Apache-2.0), which runs offline on Android.
- **Tajik model:** `alphacep/vosk-model-tajik` (Apache-2.0), a non-streaming Zipformer2 transducer model.
- **Model revision:** `b4900abb39cad697d97d6091a262bbca41fab49c`.
- **Model storage:** downloaded after the user confirms; stored in app-private support storage and reused. The model is about 264 MB and is not bundled into the APK.
- **Integrity:** SHA-256 verification for encoder, decoder and joiner; the small token file is fetched from the same pinned model revision.
- **Audio input:** mono PCM16, 16 kHz, converted to normalized float samples for inference.

The first use asks before downloading the model. After installation, Tajik voice recognition works without sending microphone audio to a cloud service. The current implementation is push-to-talk, not always-listening.

## Model quality and limitations

The model card reports word error rate (WER) of 13.85 on FLEURS Tajik and 28.21 on the Peacockery Tajik ASR corpus test split. These are upstream reported benchmark figures, not measurements from JARVIS or from the user's phone. Results can vary with dialect, microphone, noise, speaking speed and vocabulary.

Do not claim perfect Tajik recognition. A physical-device test set with Tajik speakers is still required, including:
- Tajik letters `ҳ, қ, ғ, ҷ, ӯ, ӣ, ъ`
- Everyday requests, questions and multi-sentence speech
- Colloquial forms, regional accents, fast speech and background noise
- Mixed Tajik/Russian app names and technical terms

The UI places the transcript in the text box for review before the user sends it. Do not automatically execute a device command from an uncertain transcript.

## Language profile

- Primary locale: `tg-TJ` (Tajik).
- Script: Cyrillic, including `ҳ қ ғ ҷ ӯ ӣ ъ`.
- Accept common colloquial phrasing and word-order variation.
- Preserve the original transcript for display and conversation context.
- Normalize whitespace only; do not transliterate or strip Tajik letters.

## Runtime pipeline

1. **Capture** — user taps the microphone and grants Android microphone permission.
2. **Speech-to-text (STT)** — the local Zipformer2 model transcribes Tajik audio on-device.
3. **Tajik normalization** — normalize whitespace while preserving the transcript and Tajik letters.
4. **Intent and context** — local parser recognizes explicit wake-word commands; unrecognized phrases go to the conversation AI provider.
5. **Policy gate** — calls, messages, purchases, deleting data, changing security settings, or sharing location require explicit confirmation before implementation.
6. **Response generation** — the AI provider is instructed to prefer clear Tajik when the user writes Tajik.
7. **Text-to-speech (TTS)** — system TTS is attempted for `tg-TJ`; availability and naturalness depend on the installed Android voice. A verified native-quality Tajik TTS model has not yet been integrated.

## Offline and online behavior

- Offline: the downloaded Tajik ASR model transcribes speech locally. Local command parsing can work without an AI server for supported commands.
- Online: the existing AI provider can answer open-ended questions when its configured Ollama endpoint is reachable.
- Microphone audio is not uploaded by the offline ASR engine.
- Model download is a one-time network operation and requires explicit user confirmation.
- Android background microphone access is subject to foreground-service and permission restrictions. Listening must be user-started and visible where required; no promise of unrestricted always-on listening.

## Initial command examples

| Phrase | Current behavior |
|---|---|
| «Ҷарвис, забонро ба русӣ иваз кун» | Local language-setting intent |
| «Ҷарвис, садоро нишон деҳ» | Local volume query intent |
| «Ҷарвис, батареяро санҷ» | Local battery query intent |
| «Ҷарвис, интернетро санҷ» | Local network query intent |
| Other Tajik questions | Sent to the configured AI provider |

Commands not yet mapped to a registered device tool must remain conversation text; they must not be treated as successful actions.

## Release gate

Before calling this a production-ready Tajik voice assistant:
- Build and install the APK on a physical Android device.
- Download the model and verify first-run progress, resume/retry behavior and available storage.
- Test at least 50 varied Tajik utterances with native speakers.
- Record WER, command-intent accuracy, false activation and end-to-end latency.
- Review Android system TTS pronunciation with native speakers before claiming natural Tajik speech.

