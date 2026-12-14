---
title: AI Agent Team Backend
emoji: 🤖
colorFrom: indigo
colorTo: purple
sdk: docker
pinned: false
---

# AI Agent Team - FastAPI Backend

Backend API for AI Agent Team collaboration and management using Google Gemini.

## API Endpoints
- `GET /` - Root status message
- `GET /health` - Health check and API key configuration status
- `POST /chat` - AI Agent chat generation with role context

## Environment Secrets Required
- `GEMINI_API_KEY`: Your Google Gemini API key from Google AI Studio.
