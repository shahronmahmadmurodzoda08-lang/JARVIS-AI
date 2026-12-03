# JARVIS AI

Ёрдамчии овозӣ ва матнӣ барои Android бо дастгирии фармонҳои маҳаллӣ ва модели забонӣ.

## AI chat (Ollama)

JARVIS барои ҷавобҳои матнӣ аз Ollama Chat API истифода мебарад. API-и пулакӣ лозим нест; аммо сервери Ollama ва модели интихобшуда бояд дар сервери шумо кор кунанд.

### 1. Омода кардани сервер

Дар сервери Linux Ollama насб кунед ва модели сабукро гиред:

```bash
ollama pull qwen2.5:3b
ollama serve
```

Барои пайваст кардани телефон ба сервер, Ollama-ро мустақиман ба интернет набароред. Пеши он reverse proxy бо HTTPS ва маҳдудияти дастрасӣ гузоред.

### 2. Сохтани APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release \
  --dart-define=JARVIS_OLLAMA_URL=https://YOUR-DOMAIN.example \
  --dart-define=JARVIS_OLLAMA_MODEL=qwen2.5:3b
```

`JARVIS_OLLAMA_URL` бояд суроғаи HTTPS-и сервер бошад, бе `/api/chat` дар охир. Масалан, агар URL-и шумо `https://ai.example.com` бошад, барнома худкор ба `https://ai.example.com/api/chat` муроҷиат мекунад.

Агар URL дода нашавад, JARVIS паёми равшан нишон медиҳад, ки сервери AI танзим нашудааст.

### 3. Овози тоҷикӣ (offline)

Муҳаррики шинохти овози тоҷикӣ бо sherpa-onnx кор мекунад. Файлҳои модели Zipformer2 танҳо ҳангоми фаъол кардани ин хусусият боргирӣ мешаванд; барои боргирии аввал интернет лозим аст. Пас аз боргирӣ, шинохти овоз метавонад офлайн кор кунад.

## GitHub Actions

Workflow-и `.github/workflows/build.yml` санҷишҳои Flutter ва сохтани APK-ро иҷро мекунад. APK ҳамчун artifact-и GitHub Actions нигоҳ дошта мешавад.