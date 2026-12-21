# EventPass: Flutter Stack & Project Architecture

**Project Title:** EventPass: A Cross-Platform Mobile Application for Event Discovery and QR-Based Digital Ticketing 
**Architecture Style:** Feature-First with Clean Boundaries  

---

## 1. Unified Flutter Stack (Basic + Extra Features)

| Layer | Exact Tool / Package | What It Handles (Basic + Extra) |
| :--- | :--- | :--- |
| **Architecture** | **Feature-First + Clean Boundaries** | Organizes code into `features/auth`, `events`, and `tickets` with `presentation/`, `application/`, `domain/`, and `data/` layers. |
| **State Management** | `flutter_riverpod` | Manages auth sessions, event feeds, booking states, and `AsyncValue` loading/error states across the app. |
| **Navigation & Links** | `go_router` | Handles `ShellRoute` (bottom nav bar), `redirect` (auth & organizer role guards), path/query parameters, and deep links (`/events/42`). |
| **API & Resiliency** | `dio` | Single configured client behind repositories with timeouts, `AuthInterceptor` (401 token refresh), `RetryInterceptor` (backoff + jitter), and `CircuitBreakerInterceptor`. |
| **JSON Models** | `json_annotation` + `json_serializable` | Generates type-safe `fromJson` / `toJson` parsing for Event, Ticket, and User models. |
| **Offline-First DB** | `sqflite` + `path` | Stores cached events, offline QR tickets, and a durable `outbox` table for atomic offline writes and check-ins. |
| **Auto Sync** | `connectivity_plus` + `workmanager` | Monitors network recovery and pushes queued `outbox` bookings/check-ins in the background. |
| **App Settings** | `shared_preferences` | Persists Dark/Light theme mode and language selection (English / Kurdish / Arabic). |
| **Secure Storage** | `flutter_secure_storage` | Stores JWT `access_token` and `refresh_token` securely in Android Keystore / iOS Keychain. |
| **QR Ticketing** | `qr_flutter` + `mobile_scanner` | Generates unique QR codes for booked tickets and scans/validates them at the door. |
| **Native Hardware** | `image_picker` + `permission_handler` | Camera/gallery uploads for event banners and profile photos. |
| **Resiliency Testing** | `http_mock_adapter` | Unit-tests `503` outages, `429` rate limits, and timeouts to verify retry and circuit-breaker logic. |

---

## 2. Quick Setup Commands

### Create the Project
```bash
flutter create --org com.yourname eventpass
cd eventpass
```

### Install Dependencies
```bash
flutter pub add flutter_riverpod go_router dio json_annotation sqflite path connectivity_plus workmanager shared_preferences flutter_secure_storage qr_flutter mobile_scanner image_picker permission_handler
```

### Install Dev Dependencies
```bash
flutter pub add --dev build_runner json_serializable http_mock_adapter
```

---

## 3. Project Folder Structure

Following the **Feature-First with Clean Boundaries** pattern, each feature owns its own layers while shared infrastructure lives in `app/` and `shared/`.

```text
lib/
├── main.dart                           # Entry point calling bootstrap()
├── app/
│   ├── bootstrap.dart                  # Wires up Dio, SQLite, Riverpod, and Workmanager
│   ├── router.dart                     # GoRouter table, ShellRoute, and auth/role redirects
│   └── theme.dart                      # Light/Dark themes and RTL/LTR localization setup
├── shared/
│   ├── network/
│   │   ├── dio_client.dart             # Configured Dio instance + certificate pinning
│   │   ├── auth_interceptor.dart       # Attaches JWT & handles 401 refresh
│   │   ├── retry_interceptor.dart      # Exponential backoff with jitter
│   │   └── circuit_breaker.dart        # Stops requests during server outages
│   ├── storage/
│   │   ├── local_db.dart               # SQLite database initialization & migrations
│   │   ├── outbox_service.dart         # Durable offline write queue & sync engine
│   │   ├── secure_vault.dart           # Wrapper around flutter_secure_storage
│   │   └── prefs_service.dart          # Wrapper around shared_preferences
│   └── ui/
│       ├── app_shell.dart              # Persistent BottomNavigationBar for ShellRoute
│       ├── offline_banner.dart         # Displays offline/pending sync status
│       └── primary_button.dart         # Reusable UI components
└── features/
    ├── admin/
    │   └── presentation/               # AdminUsersPage (Super Admin user & Organizer management)
    ├── auth/
    │   ├── presentation/               # LoginPage, RegisterPage, AuthController
    │   ├── application/                # LoginUseCase, AuthRepository (abstract interface)
    │   ├── domain/                     # User entity, Role enum (Attendee / Organizer)
    │   └── data/                       # ApiAuthRepository, UserDto
    ├── events/
    │   ├── presentation/               # EventFeedPage, EventDetailsPage, CreateEventPage
    │   ├── application/                # GetEvents, CreateEvent, EventRepository (interface)
    │   ├── domain/                     # Event entity, Category enum
    │   └── data/                       # EventRepositoryImpl (SQLite + Dio), EventDto
    └── tickets/
        ├── presentation/               # MyTicketsPage, TicketQrPage, OrganizerScannerPage
        ├── application/                # BookTicket, ScanTicket, TicketRepository (interface)
        ├── domain/                     # Ticket entity, CheckInStatus enum
        └── data/                       # TicketRepositoryImpl (Offline wallet + Outbox), TicketDto
```