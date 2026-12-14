# AI Agent Team Project

An AI Agent Team application featuring a FastAPI backend and a Flutter mobile/desktop client app.

## Project Structure

- `backend/`: FastAPI Python backend (`app/main.py`, `requirements.txt`)
- `app/`: Flutter mobile application (`lib/main.dart`, `pubspec.yaml`)

## Getting Started

### Backend (FastAPI)
1. Navigate to `backend/`
2. Create and activate a virtual environment:
   ```bash
   python -m venv venv
   source venv/bin/activate
   ```
3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
4. Run the development server:
   ```bash
   uvicorn app.main:app --reload
   ```

### Flutter App (`app/`)
1. Navigate to `app/`
2. Get dependencies:
   ```bash
   flutter pub get
   ```
3. Run the app:
   ```bash
   flutter run
   ```
