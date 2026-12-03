# Third-party notices

JARVIS AI includes or uses the following open-source components:

## GestureOS

- Upstream: https://github.com/Git-Frk/GestureControl
- License: MIT
- The upstream license and attribution are retained in `android/gestureos/LICENSE`.

## sherpa-onnx

- Upstream: https://github.com/k2-fsa/sherpa-onnx
- Flutter package: https://pub.dev/packages/sherpa_onnx
- License: Apache License 2.0
- Used as the local inference runtime for offline speech recognition.

## Tajik Zipformer2 speech model

- Model: https://huggingface.co/alphacep/vosk-model-tajik
- Model revision: `b4900abb39cad697d97d6091a262bbca41fab49c`
- License: Apache License 2.0
- Model files are downloaded to app-private storage after user confirmation. They are not committed to this repository or embedded in the APK.

Each upstream project retains its own copyright and license terms. See the linked repositories/model card for full notices and any additional data attribution.

## sherpa-onnx keyword spotting model

- Runtime: https://github.com/k2-fsa/sherpa-onnx (Apache-2.0).
- Model: `sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01`.
- Official upstream archive: https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2
- SHA-256: `f170013b4716e41b62b9bfd809687c207cef798ef9bc6534d524e17af9b6561a`.
- Model licence: Apache-2.0, as stated in the upstream model README. The model was trained on GigaSpeech; review GigaSpeech dataset terms separately for any redistribution or commercial deployment.
- Downloaded after explicit user opt-in and stored in app-private storage; model weights are not committed to this repository or bundled into the APK.

## Adapted JARVIS wake-word implementation

- Upstream source: https://github.com/judejulius/jarvis
- Pinned source revision: `c4926981c5902c3d80334621b1dc08cd6a9f6aab`.
- License: MIT. Copyright: Mohammad Joud Julius (2026).
- Adapted portions: English GigaSpeech KWS model selection, model file names, BPE keyword-token format, and keyword scoring configuration based on `VoiceInput.kt` / `WakeModel`.
- The full upstream Android app and its unrelated agent/UI code were not copied. The Flutter/JARVIS architecture and Tajik ASR pipeline remain in this repository.
- The MIT license text is retained here for attribution; see the upstream repository for the full license.

## MIT license notice for adapted JARVIS wake-word configuration

Copyright (c) 2026 Mohammad Joud Julius

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
