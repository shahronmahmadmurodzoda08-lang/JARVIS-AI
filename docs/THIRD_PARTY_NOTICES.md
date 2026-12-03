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
