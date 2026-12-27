import os
from unittest.mock import patch, MagicMock

from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_read_root():
    response = client.get("/")
    assert response.status_code == 200
    data = response.json()
    assert data["project"] == "AI Agent Team"
    assert data["status"] == "active"


def test_health_check():
    response = client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert isinstance(data["gemini_api_configured"], bool)


def test_chat_missing_api_key():
    with patch.dict(os.environ, {}, clear=True):
        response = client.post(
            "/chat",
            json={"prompt": "Hello AI Agent"}
        )

    assert response.status_code == 500
    assert "GEMINI_API_KEY" in response.json()["detail"]


@patch.dict(os.environ, {"GEMINI_API_KEY": "mock_test_api_key"})
@patch("app.main.genai.Client")
def test_chat_success(mock_client_class):
    mock_client = MagicMock()
    mock_response = MagicMock()
    mock_response.text = "Hello! I am ready to help."

    mock_client.models.generate_content.return_value = mock_response
    mock_client_class.return_value = mock_client

    response = client.post(
        "/chat",
        json={
            "prompt": "Write Python code",
            "agent_role": "coding_agent"
        }
    )

    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "success"
    assert data["agent_role"] == "coding_agent"
    assert data["response"] == "Hello! I am ready to help."

    mock_client.models.generate_content.assert_called_once()


@patch.dict(os.environ, {"GEMINI_API_KEY": "mock_test_api_key"})
@patch("app.main.genai.Client")
def test_chat_gemini_error(mock_client_class):
    mock_client = MagicMock()
    mock_client.models.generate_content.side_effect = Exception(
        "Gemini API rate limit exceeded"
    )
    mock_client_class.return_value = mock_client

    response = client.post(
        "/chat",
        json={"prompt": "Test error handling"}
    )

    assert response.status_code == 500
    assert "detail" in response.json()
    assert "rate limit" not in response.json()["detail"].lower()


@patch.dict(os.environ, {"GEMINI_API_KEY": "mock_test_api_key"})
@patch("app.main.genai.Client")
def test_chat_multipart_response(mock_client_class):
    class MockPart:
        text = "Multipart response works correctly."

    class MockContent:
        parts = [MockPart()]

    class MockCandidate:
        content = MockContent()

    class MockResponse:
        candidates = [MockCandidate()]

        @property
        def text(self):
            raise ValueError(
                "The response.text quick accessor only works for simple responses."
            )

    mock_client = MagicMock()
    mock_client.models.generate_content.return_value = MockResponse()
    mock_client_class.return_value = mock_client

    response = client.post(
        "/chat",
        json={"prompt": "Test multipart response"}
    )

    assert response.status_code == 200
    assert response.json()["response"] == "Multipart response works correctly."
