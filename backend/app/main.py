import os
import logging
from typing import Optional

from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from dotenv import load_dotenv
from google import genai
from google.genai import types

load_dotenv()

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

MODEL_NAME = "gemini-3.5-flash-lite"

app = FastAPI(
    title="AI Agent Team API",
    description="Backend API for AI Agent Team collaboration and management using Google Gemini",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


class ChatRequest(BaseModel):
    prompt: str = Field(
        ...,
        min_length=1,
        description="The prompt or question for the AI agent"
    )
    agent_role: Optional[str] = Field(
        None,
        description="Optional AI agent role"
    )


class ChatResponse(BaseModel):
    response: str
    agent_role: Optional[str] = None
    status: str = "success"


@app.get("/")
def read_root():
    return {
        "project": "AI Agent Team",
        "status": "active",
        "message": "Welcome to AI Agent Team FastAPI Backend with Google Gemini"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "gemini_api_configured": bool(os.getenv("GEMINI_API_KEY"))
    }


def extract_response_text(result):
    try:
        text = result.text
        if isinstance(text, str) and text.strip():
            return text.strip()
    except Exception:
        pass

    parts = []
    for candidate in (getattr(result, "candidates", None) or []):
        content = getattr(candidate, "content", None)
        for part in (getattr(content, "parts", None) or []):
            value = getattr(part, "text", None)
            if isinstance(value, str) and value.strip():
                parts.append(value.strip())

    return "\n".join(parts) or None

@app.post("/chat", response_model=ChatResponse)
def chat_with_agent(request: ChatRequest):
    api_key = os.getenv("GEMINI_API_KEY")

    if not api_key:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="GEMINI_API_KEY environment variable is not configured."
        )

    try:
        client = genai.Client(api_key=api_key)

        system_instruction = (
            "You are an expert AI agent in an AI Agent Team. "
            "Your role is: "
            f"{request.agent_role or 'Team Leader'}. "
            "Respond accurately, clearly and professionally. "
            "Give practical, step-by-step answers when appropriate."
        )

        result = client.models.generate_content(
            model=MODEL_NAME,
            contents=request.prompt,
            config=types.GenerateContentConfig(
                system_instruction=system_instruction
            )
        )

        response_text = extract_response_text(result)

        if not response_text:
            raise RuntimeError("Gemini returned an empty response.")

        return ChatResponse(
            response=response_text,
            agent_role=request.agent_role,
            status="success"
        )

    except HTTPException:
        raise
    except Exception as exc:
        logger.error("Gemini API error: %s", exc, exc_info=True)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to generate response from Gemini API. Please try again later."
        )
