# Tajik-first Voice Engine

## Product requirement

Tajik is a first-class language for JARVIS, not a translated fallback. The voice stack must understand natural Tajik conversation and commands, preserve conversation context, and respond in understandable Tajik speech.

## Language profile

- Primary locale: `tg-TJ` (Tajik).
- Script: Cyrillic, including `ҳ қ ғ ҷ ӯ ӣ ъ`.
- Accept common colloquial phrasing, word-order variation, and regional pronunciation without requiring users to speak like a textbook.
- Keep a normalized text form for intent matching, but preserve the original transcript for display and conversation context.
- Never silently reinterpret a low-confidence transcript as a device action.

## Runtime pipeline

1. **Capture** — user starts voice mode or explicitly enables a visible, permission-backed foreground listening session.
2. **Speech-to-text (STT)** — a provider adapter returns transcript, detected locale, confidence where available, and whether recognition was on-device or network-backed.
3. **Tajik normalization** — normalize Unicode and whitespace; preserve Tajik letters. Add carefully tested colloquial aliases only for intent matching.
4. **Intent and context** — classify as conversation, device command, search, or clarification. Resolve pronouns and follow-up phrases against recent dialogue.
5. **Policy gate** — read-only and reversible actions may run under granted permissions; calls, messages, purchases, deleting data, changing security settings, or sharing location require explicit confirmation.
6. **Response generation** — prefer Tajik output when the user speaks Tajik; do not translate proper names, app names, URLs, or code identifiers unnecessarily.
7. **Text-to-speech (TTS)** — select a verified Tajik voice when installed/available. If not, show the Tajik text and clearly indicate that a natural Tajik voice is not available; do not claim another language voice is Tajik.

## Offline and online behavior

- Offline: local wake-word detection and supported local intents; local STT/TTS only when a compatible Tajik model is installed and tested on the device.
- Online: provider-based STT/AI/TTS may be used only when enabled by the user and connectivity is available.
- The app must disclose the active mode. Never upload microphone audio silently.
- Android background microphone access is subject to Android foreground-service and permission restrictions. Listening must be user-started and visible where required; no promise of unrestricted always-on listening.

## Model acceptance tests

A Tajik STT model is not accepted based only on its language label. Test at least:
- Clear speech with all letters: `ҳ, қ, ғ, ҷ, ӯ, ӣ, ъ`.
- Everyday requests: `Ҷарвис, соат чанд аст?`, `Ба модарам занг задан мехоҳам`, `Интернетро кушо`.
- Colloquial variants, fast speech, pauses, background noise, and male/female voices.
- Mixed Tajik/Russian app names and common technical terms.
- False-activation rate and command intent accuracy, not only word error rate.

TTS acceptance requires native-speaker review of pronunciation, stress, rhythm, and intelligibility. A generic multilingual voice must not be labelled as Tajik without this review.

## Initial command examples

| User phrase | Intent | Safety |
|---|---|---|
| «Ҷарвис, чароғакро фурӯзон кун» | flashlight.toggle_on | Execute after permission |
| «Wi-Fi-ро кушо» | settings.open_wifi | Open system settings; user confirms toggle |
| «Ба модарам занг зан» | phone.call_contact | Ask which contact if ambiguous; confirm before call |
| «Ба ӯ паём фирист» | messaging.send | Resolve recipient and message; require confirmation |
| «Ҳаворо ҷустуҷӯ кун» | web.search_weather | Online; clarify location if missing |

## Release gate

Do not advertise “full Tajik offline voice assistant” until the selected STT and TTS models pass the test set on a physical Android device. Keep provider interfaces replaceable so a verified Tajik model can be added without rewriting the assistant or command system.
