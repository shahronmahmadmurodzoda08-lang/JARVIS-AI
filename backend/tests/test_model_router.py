import json

import pytest

from app.model_router import GeminiModelRouter, ModelUnavailable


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

    monkeypatch.setattr("app.model_router.urlopen", fake_urlopen)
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


def test_chat_uses_phone_memory_as_facts(monkeypatch):
    from app import main

    captured = {}

    class FakeMemory:
        def recent(self, _session_id):
            return []

        def add(self, _session_id, _role, _content):
            return None

    class FakeModel:
        model = "fake-online"

        def reply(self, messages):
            captured["messages"] = messages
            return "Ман ёддошти шуморо фаҳмидам."

    monkeypatch.setattr(main, "memory", FakeMemory())
    monkeypatch.setattr(main, "online_model", FakeModel())

    from types import SimpleNamespace

    response = main.chat(
        main.ChatRequest(
            message="Ман кадом забонро меомӯзам?",
            session_id="test-session-123",
            mode="online",
            memory=["Ман забони англисиро меомӯзам."],
        ),
        SimpleNamespace(client=SimpleNamespace(host="127.0.0.1")),
    )

    assert response.reply == "Ман ёддошти шуморо фаҳмидам."
    assert "Ман забони англисиро меомӯзам." in captured["messages"][0]["content"]
    assert "facts only" in captured["messages"][0]["content"]
