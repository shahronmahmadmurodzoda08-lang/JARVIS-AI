"""JARVIS AI local backend API."""
from __future__ import annotations

import os
import re
from typing import Literal

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

from .memory_store import MemoryStore
from .model_router import LocalModelRouter, ModelUnavailable

app = FastAPI(title="JARVIS AI Backend", version="0.1.0")
memory = MemoryStore(os.getenv("JARVIS_DB_PATH", "backend/data/jarvis.sqlite3"))
model = LocalModelRouter()

SYSTEM_PROMPT = (
    "You are JARVIS AI, a precise multilingual assistant. "
    "Reply in the language used by the user. If the user writes Tajik, "
    "answer in natural Tajik and preserve the letters ҳ, қ, ҷ, ғ, ӯ, ӣ and ъ. "
    "Do not claim to control a device or perform an action unless a tool "
    "actually confirmed that action. Ask before destructive or sensitive actions."
)


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=8000)
    session_id: str = Field(default="default", min_length=1, max_length=80)
    mode: Literal["offline", "online"] = "offline"


class ChatResponse(BaseModel):
    reply: str
    mode: str
    model: str


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "service": "jarvis-ai-backend"}


@app.post("/chat", response_model=ChatResponse)
def chat(payload: ChatRequest) -> ChatResponse:
    if payload.mode == "online":
        raise HTTPException(
            status_code=501,
            detail="Online provider ҳоло пайваст нашудааст; Offline-ро интихоб кун.",
        )

    # Avoid control characters in identifiers while retaining normal IDs.
    session_id = re.sub(r"[^a-zA-Z0-9_.:-]", "_", payload.session_id)
    history = memory.recent(session_id)
    messages = [{"role": "system", "content": SYSTEM_PROMPT}]
    messages.extend(history)
    messages.append({"role": "user", "content": payload.message})

    try:
        answer = model.reply(messages)
    except ModelUnavailable as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc

    memory.add(session_id, "user", payload.message)
    memory.add(session_id, "assistant", answer)
    return ChatResponse(reply=answer, mode="offline", model=model.model)
