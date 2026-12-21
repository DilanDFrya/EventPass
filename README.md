# EventPass

A cross-platform Flutter application for campus event discovery and QR-based digital ticketing, paired with a Python **FastAPI** REST backend (SQLite default, PostgreSQL-ready).

## Project Structure

```text
eventpass/
├── lib/
│   ├── main.dart          # Entry point calling bootstrap()
│   ├── app/               # Bootstrap, GoRouter, Material 3 themes & LTR/RTL l10n
│   ├── shared/            # Dio client, AuthInterceptor, SecureVault, PrefsService, UI
│   ├── features/
│   │   ├── admin/         # Super Admin user & Organizer management
│   │   ├── auth/          # Authentication, role separation, profile (Phase 2)
│   │   ├── events/        # Event discovery & organizer CRUD (Phase 3)
│   │   └── tickets/       # Booking, QR wallet & door scanner (Phase 4)
│   └── Docs/              # Specifications, architecture, and phased plan
├── test/                  # Flutter unit & widget tests
└── backend/               # FastAPI + SQLAlchemy REST API (SQLite / PostgreSQL)
```

See the documentation in `lib/Docs/`:
- [Features Specification](lib/Docs/eventpass_features_specification.md)
- [Flutter Stack & Folder Structure](lib/Docs/eventpass_flutter_stack_folder_structure.md)
- [Phased Development Plan](lib/Docs/eventpass_phased_development_plan.md)

## Current Progress

- [x] **Phase 1:** Project Setup & Core Foundation (dependencies, folder structure, theming, EN/KU/AR LTR/RTL, `SharedPreferences`, `ProviderScope`)
- [x] **Phase 2:** Authentication, Security & Navigation (`User`/`Role` with `attendee`, `organizer`, `super_admin`, `SecureVault`, `Dio` + `AuthInterceptor`, Attendee-only Register + Login/Profile UI, role-guarded `GoRouter`) + FastAPI `/v1/auth/*` & `/v1/admin/users` + Super Admin `/dashboard`
- [x] **Phase 3:** Event Discovery & Management (Full CRUD, search/category/date/availability filters, Organizer Dashboard) + FastAPI `/v1/events/*` backend & sample seeds
- [x] **Phase 4:** Ticket Booking & QR Code System (one-tap booking/cancel, My Tickets, `qr_flutter` QR pass, `mobile_scanner` door scanner, duplicate-scan prevention, live check-in bars) + FastAPI `/v1/tickets/*`
- [x] **Phase 5:** Network Resiliency (`RetryInterceptor`, `CircuitBreakerInterceptor`, SSL pinning)
- [x] **Phase 6:** Native Hardware, Deep Linking & Localization (`image_picker` + `permission_handler` uploads, `/events/:id` deep links + Android/iOS config, custom Sorani Kurdish `ku` date/time & Material/Cupertino localizations, EN/KU/AR RTL polish) + FastAPI `/v1/uploads`
- [x] **Phase 7:** Testing, Documentation & Final Demo Prep (`http_mock_adapter` resiliency tests, `RedactedLogInterceptor` runtime log check, DB health check, [2-phone demo script](lib/Docs/eventpass_demo_script.md))

---

## How to Run the App

### Prerequisites

- **Flutter SDK** `3.47+` (Dart `3.13+`)
- **Python** `3.11+` (for the FastAPI backend)
- An Android Emulator, iOS Simulator, or physical phone

### 1. Start the Backend API (Terminal 1)

On Windows PowerShell:

```powershell
cd backend

# First-time setup (already created if .venv exists):
python -m venv .venv
.\.venv\Scripts\pip.exe install -r requirements.txt

# Optional: copy .env.example to .env to customize JWT_SECRET_KEY or DATABASE_URL
Copy-Item .env.example .env

# Seed demo accounts (Super Admin, Organizer, Attendee) and sample events
.\.venv\Scripts\python.exe seed.py

# Run the FastAPI server
.\.venv\Scripts\uvicorn.exe app.main:app --reload --host 0.0.0.0 --port 8000
```

Once running:
- **Super Admin Dashboard:** `http://localhost:8000/dashboard` (manage users & Organizer accounts)
- **Health check:** `http://localhost:8000/health`
- **Interactive API docs (Swagger UI):** `http://localhost:8000/docs`

**Seeded Demo Accounts:**
- **Super Admin (Dashboard):** `admin@eventpass.dev` / `SuperAdmin123!`
- **Organizer (App):** `organizer@eventpass.dev` / `Organizer123!` *(created/managed via `/dashboard`)*
- **Attendee (App):** `attendee@eventpass.dev` / `Attendee123!` *(public app registration creates Attendee accounts only)*

> To switch from SQLite to PostgreSQL later, see [backend/README.md](backend/README.md).

### 2. Run the Flutter App (Terminal 2)

From the project root (`eventpass/`):

```powershell
flutter pub get
```

Then launch pointing to the backend URL via `--dart-define=API_BASE_URL=...`:

- **Android Emulator:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/v1
  ```
- **iOS Simulator / Desktop:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://localhost:8000/v1
  ```
- **Physical phone on the same Wi-Fi** (find your PC IP with `ipconfig`):
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:8000/v1
  ```
- **Hosted production API:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=https://your-api-domain/v1
  ```

> **Windows note:** Building the Windows desktop target with Flutter plugins requires Developer Mode (`start ms-settings:developers`). Android, iOS, and tests work without it.
>
> **Android HTTP note:** Android 9+ blocks plain `http://` traffic unless cleartext traffic is enabled for debug builds in `android/app/src/debug/AndroidManifest.xml`.

---

## Testing & Code Generation

### Flutter

```powershell
# Static analysis
flutter analyze

# Unit & widget tests
flutter test

# Regenerate json_serializable files (after editing DTOs)
dart run build_runner build
```

### Backend

```powershell
cd backend
.\.venv\Scripts\pytest.exe -v
```
