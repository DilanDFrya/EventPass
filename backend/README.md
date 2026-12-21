# EventPass Backend (FastAPI + SQLite / PostgreSQL)

Python REST API matching the EventPass Flutter client contract across Phases 2–6.

## 1. Setup & Run

**Windows PowerShell:**
```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\pip.exe install -r requirements.txt
Copy-Item .env.example .env
.\.venv\Scripts\python.exe seed.py
.\.venv\Scripts\uvicorn.exe app.main:app --reload --host 0.0.0.0 --port 8000
```

**Git Bash (`MINGW64`):**
```bash
cd backend
./.venv/Scripts/uvicorn.exe app.main:app --reload --host 0.0.0.0 --port 8000
```

- Health check: `http://localhost:8000/health`
- Super Admin User Management Dashboard: `http://localhost:8000/dashboard`
- Interactive API docs (Swagger UI): `http://localhost:8000/docs`

## 2. Connect the Flutter App

- **Android Emulator:** `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/v1`
- **Edge / Web / iOS Simulator / Desktop:** `flutter run --dart-define=API_BASE_URL=http://localhost:8000/v1`
- **Physical phone on same Wi-Fi:** `flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:8000/v1`

## 3. Switch from SQLite to PostgreSQL

1. Uncomment `psycopg[binary]` in `requirements.txt` and run `pip install -r requirements.txt`.
2. Update `DATABASE_URL` in `.env`:
   ```env
   DATABASE_URL=postgresql+psycopg://user:password@localhost:5432/eventpass
   ```

## 4. Seed Demo Accounts & Events

```powershell
.\.venv\Scripts\python.exe seed.py
```

- **Super Admin:** `admin@eventpass.dev` / `SuperAdmin123!`
- **Organizer:** `organizer@eventpass.dev` / `Organizer123!`
- **Attendee:** `attendee@eventpass.dev` / `Attendee123!`
- Plus 6 sample campus events across `tech`, `sports`, `workshops`, and `seminars`.

## 5. Run Backend Tests

```powershell
.\.venv\Scripts\pytest.exe -v
```

## Implemented Endpoints

| Group | Method | Path | Auth | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Health | `GET` | `/health` | Public | Verifies API + DB (`SELECT 1`) |
| Auth | `POST` | `/v1/auth/register` | Public | Create attendee account (Attendee-only self-registration) |
| Auth | `POST` | `/v1/auth/login` | Public | Returns JWT access + refresh tokens |
| Auth | `POST` | `/v1/auth/refresh` | Public | Rotates refresh token, rejects reuse |
| Auth | `GET`/`PATCH` | `/v1/auth/me` | Bearer | View/update profile |
| Auth | `POST` | `/v1/auth/logout` | Public | Revokes refresh token (`204`) |
| Admin | `GET` | `/v1/admin/users` | Super Admin | List/filter users (`role`, `search`) |
| Admin | `POST` | `/v1/admin/users` | Super Admin | Create Organizer / Attendee / Super Admin account |
| Admin | `PATCH` | `/v1/admin/users/{id}` | Super Admin | Update user role, profile, or password |
| Admin | `DELETE` | `/v1/admin/users/{id}` | Super Admin | Delete user account (`204`) |
| Dashboard | `GET` | `/dashboard` | Public UI (Super Admin login) | Web dashboard for managing users & Organizer accounts |
| Events | `GET` | `/v1/events` | Public | Search & filter (`q`, `category`, `date_from`, `date_to`, `available_only`, `include_cancelled`) |
| Events | `GET` | `/v1/events/mine` | Organizer | Lists organizer's own events + `checked_in_count` |
| Events | `GET` | `/v1/events/{id}` | Public | Event details + live seat/check-in counts |
| Events | `POST` | `/v1/events` | Organizer | Create event |
| Events | `PATCH` | `/v1/events/{id}` | Organizer (owner) | Update event |
| Events | `POST` | `/v1/events/{id}/cancel` | Organizer (owner) | Mark cancelled |
| Events | `DELETE` | `/v1/events/{id}` | Organizer (owner) | Delete event |
| Tickets | `POST` | `/v1/tickets` | Bearer | Atomic booking (`X-Op-Id` idempotent) |
| Tickets | `GET` | `/v1/tickets/me` | Bearer | Attendee ticket wallet |
| Tickets | `GET` | `/v1/tickets/{id}` | Owner / Organizer | Ticket details & QR code |
| Tickets | `POST` | `/v1/tickets/{id}/cancel` | Owner | Release seat (`X-Op-Id` idempotent) |
| Tickets | `POST` | `/v1/tickets/check-in` | Organizer (owner) | Duplicate-scan prevention (`X-Op-Id` idempotent) |
| Uploads | `POST` | `/v1/uploads` | Bearer | JPEG/PNG/WebP image upload (max 5 MB) |
| Static | `GET` | `/uploads/{filename}` | Public | Serves uploaded banner/avatar images |
