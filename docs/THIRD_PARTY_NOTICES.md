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

- Upstream: https://github.com/k2-fsa/sherpa-onnx
- Model: `sherpa-onnx-kws-zipformer-zh-en-3M-2025-12-20`
- Source archive: https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-zh-en-3M-2025-12-20.tar.bz2
- SHA-256: `68447f4fbc67e70eee3a93961f36e81e98f47aef73ce7e7ca00885c6cd3616a6`
- The upstream sherpa-onnx repository is Apache-2.0. The source ModelScope model repository declares Apache-2.0, but the GitHub release archive itself contains no separate model licence/NOTICE file; model-weight redistribution terms have not been independently confirmed by the maintainers.
- Downloaded on first explicit activation and stored in app-private storage; not bundled in the APK. Do not redistribute the weights until their specific terms are confirmed.
- Model language coverage: Chinese and English. The configured English phoneme sequence for "Jarvis" is experimental for Tajik-accented pronunciation.
