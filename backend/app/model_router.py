"""Model routing for JARVIS: free hosted Gemini online, Ollama offline."""
from __future__ import annotations

import json
import os
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


class ModelUnavailable(RuntimeError):
    pass


class LocalModelRouter:
    """Optional Ollama endpoint; useful when a local model server is available."""

    def __init__(
        self,
        base_url: str | None = None,
        model: str | None = None,
        timeout: float = 90.0,
    ) -> None:
        self.base_url = (base_url or os.getenv(
            "JARVIS_OLLAMA_URL", "http://127.0.0.1:11434"
        )).rstrip("/")
        self.model = model or os.getenv("JARVIS_MODEL", "qwen2.5:3b")
        self.timeout = timeout

    def reply(self, messages: list[dict[str, str]]) -> str:
        payload = json.dumps({
            "model": self.model,
            "messages": messages,
            "stream": False,
        }).encode("utf-8")
        request = Request(
            f"{self.base_url}/api/chat",
            data=payload,
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        try:
            with urlopen(request, timeout=self.timeout) as response:
                data = json.loads(response.read().decode("utf-8"))
        except (HTTPError, URLError, TimeoutError, OSError) as exc:
            raise ModelUnavailable(
                "Модели маҳаллӣ дастрас нест. Ollama-ро оғоз карда, "
                f"модели {self.model}-ро насб кун."
            ) from exc
        except (json.JSONDecodeError, UnicodeDecodeError, KeyError, TypeError) as exc:
            raise ModelUnavailable("Ҷавоби модели маҳаллӣ нодуруст аст.") from exc

        message = data.get("message", {})
        content = message.get("content")
        if not isinstance(content, str) or not content.strip():
            raise ModelUnavailable("Модел ҷавоби холӣ баргардонд.")
        return content.strip()


class GeminiModelRouter:
    """Gemini Developer API adapter. Keep the API key on the server, never in APK."""

    def __init__(
        self,
        api_key: str | None = None,
        model: str | None = None,
        timeout: float = 45.0,
    ) -> None:
        self.api_key = api_key or os.getenv("JARVIS_GEMINI_API_KEY", "")
        self.model = model or os.getenv(
            "JARVIS_GEMINI_MODEL", "gemini-3.1-flash-lite"
        )
        self.timeout = timeout

    def reply(self, messages: list[dict[str, str]]) -> str:
        if not self.api_key:
            raise ModelUnavailable(
                "Калиди ройгони Gemini дар сервер танзим нашудааст."
            )

        system_text = "\n\n".join(
            item["content"] for item in messages if item.get("role") == "system"
        )
        contents = []
        for item in messages:
            role = item.get("role")
            text = item.get("content", "")
            if role == "system" or not text:
                continue
            contents.append({
                "role": "model" if role == "assistant" else "user",
                "parts": [{"text": text}],
            })
        if not contents:
            raise ModelUnavailable("Паёми корбар холӣ аст.")

        payload: dict[str, object] = {
            "contents": contents,
            "generationConfig": {
                "temperature": 0.4,
                "maxOutputTokens": 1024,
            },
        }
        if system_text:
            payload["systemInstruction"] = {"parts": [{"text": system_text}]}

        endpoint = (
            "https://generativelanguage.googleapis.com/v1beta/models/"
            f"{self.model}:generateContent"
        )
        request = Request(
            endpoint,
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "Content-Type": "application/json",
                "x-goog-api-key": self.api_key,
            },
            method="POST",
        )
        try:
            with urlopen(request, timeout=self.timeout) as response:
                data = json.loads(response.read().decode("utf-8"))
        except HTTPError as exc:
            # Do not include request headers or the API key in client-facing errors.
            if exc.code == 429:
                raise ModelUnavailable(
                    "Лимити ройгони Gemini муваққатан тамом шуд. Баъдтар кӯшиш кун."
                ) from exc
            raise ModelUnavailable(
                f"Gemini API хатогӣ дод (HTTP {exc.code})."
            ) from exc
        except (URLError, TimeoutError, OSError) as exc:
            raise ModelUnavailable(
                "Ба сервери AI пайваст нашуд. Интернетро санҷ."
            ) from exc
        except (json.JSONDecodeError, UnicodeDecodeError, TypeError) as exc:
            raise ModelUnavailable("Ҷавоби Gemini формати нодуруст дорад.") from exc

        try:
            candidates = data["candidates"]
            parts = candidates[0]["content"]["parts"]
            answer = "".join(
                part.get("text", "") for part in parts if isinstance(part, dict)
            ).strip()
        except (KeyError, IndexError, TypeError):
            answer = ""
        if not answer:
            raise ModelUnavailable(
                "Gemini ҷавоби матнӣ надод. Шояд дархостро рад кардааст."
            )
        return answer
