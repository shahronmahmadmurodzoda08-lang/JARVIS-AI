from app.memory_store import MAX_MESSAGES_PER_SESSION, MemoryStore


def test_conversation_history_is_bounded_per_session(tmp_path):
    store = MemoryStore(tmp_path / "jarvis.sqlite3")

    for index in range(MAX_MESSAGES_PER_SESSION + 10):
        role = "user" if index % 2 == 0 else "assistant"
        store.add("session-one", role, f"message-{index}")

    recent = store.recent("session-one", limit=50)
    assert len(recent) == MAX_MESSAGES_PER_SESSION
    assert recent[0]["content"] == "message-10"
    assert recent[-1]["content"] == f"message-{MAX_MESSAGES_PER_SESSION + 9}"
    assert store.recent("another-session") == []
