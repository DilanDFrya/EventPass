# EventPass Backend (FastAPI + SQLite / PostgreSQL)

Python REST API matching the EventPass Flutter client contract.

## 1. Setup & Run (Windows PowerShell)

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Interactive API docs (Swagger UI): `http://localhost:8000/docs`

## 2. Connect the Flutter App

- **Android Emulator:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/v1
  ```
- **iOS Simulator / Desktop:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://localhost:8000/v1
  ```
- **Physical phone on the same Wi-Fi:**
  Find your PC IP with `ipconfig` and run:
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:8000/v1
  ```

## 3. Switch from SQLite to PostgreSQL

1. Uncomment `psycopg[binary]` in `requirements.txt` and run `pip install -r requirements.txt`.
2. Update `DATABASE_URL` in `.env`:
   ```env
   DATABASE_URL=postgresql+psycopg://user:password@localhost:5432/eventpass
   ```

## 4. Run Backend Tests

```powershell
pytest
```

## Implemented Endpoints (Phase 2)

| Method | Path | Auth | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/health` | Public | Server health check |
| `POST` | `/v1/auth/register` | Public | Register attendee or organizer account |
| `POST` | `/v1/auth/login` | Public | Sign in and receive JWT access + refresh tokens |
| `POST` | `/v1/auth/refresh` | Public | Rotate refresh token and issue a fresh token pair |
| `GET` | `/v1/auth/me` | Bearer | Return the current authenticated user |
| `PATCH` | `/v1/auth/me` | Bearer | Update name, department, or photo URL |
| `POST` | `/v1/auth/logout` | Public | Revoke refresh token (`204 No Content`) |
