import json

import pytest

from backend.app.model_router import GeminiModelRouter, ModelUnavailable


class FakeResponse:
    def __init__(self, payload: dict):
        self.payload = json.dumps(payload).encode("utf-8")

    def __enter__(self):
        return self

    def __exit__(self, *_args):
        return False

    def read(self):
        return self.payload


def test_gemini_requires_server_side_api_key(monkeypatch):
    monkeypatch.delenv("JARVIS_GEMINI_API_KEY", raising=False)
    router = GeminiModelRouter(api_key="")
    with pytest.raises(ModelUnavailable, match="танзим нашудааст"):
        router.reply([{"role": "user", "content": "Салом"}])


def test_gemini_maps_chat_history_and_extracts_answer(monkeypatch):
    monkeypatch.delenv("JARVIS_GEMINI_API_KEY", raising=False)
    captured = {}

    def fake_urlopen(request, timeout):
        captured["request"] = request
        captured["timeout"] = timeout
        return FakeResponse({
            "candidates": [{
                "content": {"parts": [{"text": "Салом! Ман JARVIS."}]}
            }]
        })

    monkeypatch.setattr("backend.app.model_router.urlopen", fake_urlopen)
    router = GeminiModelRouter(api_key="test-secret", model="test-model")
    answer = router.reply([
        {"role": "system", "content": "You are JARVIS."},
        {"role": "user", "content": "Салом"},
        {"role": "assistant", "content": "Салом!"},
        {"role": "user", "content": "Чӣ хизмат?"},
    ])

    request = captured["request"]
    payload = json.loads(request.data.decode("utf-8"))
    assert answer == "Салом! Ман JARVIS."
    assert request.get_header("X-goog-api-key") == "test-secret"
    assert payload["systemInstruction"]["parts"][0]["text"] == "You are JARVIS."
    assert [item["role"] for item in payload["contents"]] == [
        "user", "model", "user"
    ]
    assert payload["contents"][-1]["parts"][0]["text"] == "Чӣ хизмат?"
