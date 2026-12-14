import os
import logging
from typing import Optional
from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from dotenv import load_dotenv
import google.generativeai as genai

load_dotenv()

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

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
    prompt: str = Field(..., min_length=1, description="The prompt or question for the AI agent")
    agent_role: Optional[str] = Field(None, description="Optional agent role (e.g., coding_agent, planner, reviewer)")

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
    api_key_configured = bool(os.getenv("GEMINI_API_KEY"))
    return {
        "status": "healthy",
        "gemini_api_configured": api_key_configured
    }

@app.post("/chat", response_model=ChatResponse)
def chat_with_agent(request: ChatRequest):
    try:
        api_key = os.getenv("GEMINI_API_KEY")
        if not api_key:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="GEMINI_API_KEY environment variable is not set. Please configure GEMINI_API_KEY."
            )
        
        genai.configure(api_key=api_key)

        effective_prompt = request.prompt
        system_instruction = None
        if request.agent_role:
            system_instruction = (
                f"You are an expert AI agent in an AI Agent Team. "
                f"Your role is: {request.agent_role}. "
                f"Respond accurately and professionally according to this role."
            )

        model_names = ["gemini-1.5-flash", "gemini-1.5-pro", "gemini-pro"]
        response_text = None
        last_error = None

        for model_name in model_names:
            try:
                if system_instruction:
                    try:
                        model = genai.GenerativeModel(model_name, system_instruction=system_instruction)
                        res = model.generate_content(effective_prompt)
                        if res and hasattr(res, 'text'):
                            response_text = res.text
                            break
                    except TypeError:
                        model = genai.GenerativeModel(model_name)
                        prompt_with_role = f"[Role: {request.agent_role}]\n\n{effective_prompt}"
                        res = model.generate_content(prompt_with_role)
                        if res and hasattr(res, 'text'):
                            response_text = res.text
                            break
                else:
                    model = genai.GenerativeModel(model_name)
                    res = model.generate_content(effective_prompt)
                    if res and hasattr(res, 'text'):
                        response_text = res.text
                        break
            except Exception as ex:
                last_error = ex
                logger.warning(f"Error calling model {model_name}: {ex}")
                continue

        if response_text is None:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail=f"Failed to generate response from Gemini API: {str(last_error or 'Unknown error')}"
            )

        return ChatResponse(
            response=response_text,
            agent_role=request.agent_role,
            status="success"
        )

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error in /chat: {e}", exc_info=True)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"An unexpected error occurred: {str(e)}"
        )
