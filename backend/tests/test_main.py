import os
import pytest
from fastapi.testclient import TestClient
from unittest.mock import patch, MagicMock

from app.main import app

client = TestClient(app)

def test_read_root():
    """Test GET / endpoint returns expected project details."""
    response = client.get("/")
    assert response.status_code == 200
    data = response.json()
    assert data["project"] == "AI Agent Team"
    assert data["status"] == "active"
    assert "message" in data

def test_health_check():
    """Test GET /health endpoint returns healthy status and API configuration state."""
    response = client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert "gemini_api_configured" in data
    assert isinstance(data["gemini_api_configured"], bool)

def test_chat_missing_api_key():
    """Test POST /chat handles missing GEMINI_API_KEY gracefully with an error response."""
    old_key = os.environ.get("GEMINI_API_KEY")
    if "GEMINI_API_KEY" in os.environ:
        del os.environ["GEMINI_API_KEY"]
    
    try:
        response = client.post("/chat", json={"prompt": "Hello AI Agent"})
        assert response.status_code == 500
        data = response.json()
        assert "GEMINI_API_KEY" in data["detail"]
    finally:
        if old_key is not None:
            os.environ["GEMINI_API_KEY"] = old_key

@patch("google.generativeai.GenerativeModel")
@patch("google.generativeai.configure")
def test_chat_success(mock_configure, mock_generative_model_class):
    """Test POST /chat with valid payload and mocked Gemini response."""
    os.environ["GEMINI_API_KEY"] = "mock_test_api_key"
    
    mock_model = MagicMock()
    mock_response = MagicMock()
    mock_response.text = "Hello! I am ready to help as your coding agent."
    mock_model.generate_content.return_value = mock_response
    mock_generative_model_class.return_value = mock_model

    response = client.post("/chat", json={"prompt": "Write Python code", "agent_role": "coding_agent"})
    
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "success"
    assert data["agent_role"] == "coding_agent"
    assert data["response"] == "Hello! I am ready to help as your coding agent."
    
    # Verify mock calls
    mock_configure.assert_called_once_with(api_key="mock_test_api_key")
    mock_model.generate_content.assert_called()

@patch("google.generativeai.GenerativeModel")
@patch("google.generativeai.configure")
def test_chat_gemini_error(mock_configure, mock_generative_model_class):
    """Test POST /chat handles Gemini API errors or exceptions correctly."""
    os.environ["GEMINI_API_KEY"] = "mock_test_api_key"
    
    mock_model = MagicMock()
    mock_model.generate_content.side_effect = Exception("Gemini API rate limit exceeded")
    mock_generative_model_class.return_value = mock_model

    response = client.post("/chat", json={"prompt": "Test error handling"})
    
    assert response.status_code == 500
    data = response.json()
    assert "detail" in data
