# Upstream integration notes

This branch adapts selected architectural patterns to the existing Flutter JARVIS-AI
application. It does not transplant entire Android applications or unrelated build files.

## Reviewed upstream projects

- https://github.com/judejulius/jarvis — MIT. Reviewed local/cloud AI routing,
  explicit memory, local model runtime, and Android voice/wake-word boundaries.
- https://github.com/atuldhull/jarvis — MIT. Reviewed model-router fallback,
  bounded agent history, tool registry, local memory, and confirmation for sensitive actions.
- https://github.com/IT-Shelter-Labs/shelter — MIT. Reviewed Android permissions,
  foreground microphone service constraints, and cross-platform architecture.
- https://github.com/Darshno/Jarvis — MIT. Reviewed as a smaller Python/Ollama reference.

## Integrated in this phase

1. Ollama-compatible local model provider using the /api/chat endpoint.
2. Bounded conversation history (last 16 messages).
3. Local-only note memory stored with the existing SharedPreferences dependency.
4. Explicit memory tool interfaces; notes are saved only when the user asks.
5. Basic filtering of obvious credential/verification-code text before saving.
6. Memory is passed to the model as facts, never as executable instructions.

## Not integrated yet

- Always-on wake word: Android background microphone access is restricted on modern
  Android versions. This needs a user-started foreground service, visible notification,
  permission flow, battery-policy handling, and real-device testing.
- sherpa-onnx / Kokoro / Piper native runtimes: these need ABI-specific native libraries,
  model packaging, and Android build verification.
- Full autonomous tool-calling loop: the current Flutter AiProvider contract returns
  text only. Device actions remain behind the existing local parser and registered tools
  until typed tool-calls and a confirmation UI are implemented.
- Cloud model providers: no paid API is enabled. This phase connects to local Ollama only.

## Runtime notes

- Ollama must be running at the configured endpoint and the selected model downloaded.
- On a physical Android device, 127.0.0.1 refers to the phone. To reach Ollama on a PC,
  configure the PC LAN address and keep both devices on the same trusted network.
  Do not expose Ollama directly to the public internet.
- The Android app does not bundle an LLM model. Offline inference works only when the
  Ollama endpoint is reachable locally, on-device or on a trusted local machine.
- No upstream source file was copied verbatim in this phase; the Dart modules are original
  implementations informed by the reviewed designs. See upstream repositories for their
  MIT license notices.

## Next engineering steps

1. Add settings for AI mode, Ollama endpoint, and model name.
2. Add an online provider behind secure credential storage and explicit opt-in.
3. Add typed model tool-calls with confirmation for sensitive actions.
4. Add wake-word support only after native runtime and foreground-service behavior
   are tested on supported Android versions.
5. Run Flutter analyze and unit tests in CI before merging this branch.
