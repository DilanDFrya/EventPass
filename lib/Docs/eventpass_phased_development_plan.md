# EventPass: Phased Development Plan

**Project Title:** EventPass: A Cross-Platform Mobile Application for Event Discovery and QR-Based Digital Ticketing
**Architecture:** Feature-First with Clean Boundaries (`flutter_riverpod`, `go_router`, `dio`, `sqflite`)

This plan breaks the development of **EventPass** into 7 structured phases so you can build, test, and verify each layer before moving on.

---

## Phase 1: Project Setup & Core Foundation
**Goal:** Establish the project structure, dependencies, theming, and base app shell.

* [x] Initialize the Flutter project (`flutter create --org com.yourname eventpass`).
* [x] Install all required dependencies and dev dependencies (`build_runner`, `json_serializable`, `http_mock_adapter`).
* [x] Create the **Feature-First** folder structure (`app/`, `shared/`, `features/auth`, `events`, `tickets`).
* [x] Implement `shared_preferences` service (`prefs_service.dart`) for saving theme and language settings.
* [x] Set up Light Mode, Dark Mode, and basic localization/RTL configuration in `app/theme.dart`.
* [x] Configure `app/bootstrap.dart` to initialize Riverpod (`ProviderScope`) and core services before `runApp()`.

**Milestone:** The app launches cleanly with a working theme toggle and organized folder structure.

---

## Phase 2: Authentication, Security & Navigation
**Goal:** Build secure login/registration, role-based access, and centralized routing.

* [x] Create the `User` entity and `Role` enum (`attendee`, `organizer`, `super_admin`) in `features/auth/domain/`.
* [x] Implement `secure_vault.dart` using `flutter_secure_storage` to store JWT access and refresh tokens.
* [x] Build the base `Dio` client (`dio_client.dart`) and `AuthInterceptor` (attaches JWT and handles `401` token refresh).
* [x] Build the Login, Attendee-only Register, and Profile UI screens with form validation.
* [x] Add the **Super Admin** role and **User Management Dashboard** (`/dashboard` web UI + `/admin` app screen) to create and manage Organizer accounts and users.
* [x] Configure `go_router` (`app/router.dart`) with:
  * `ShellRoute` for the persistent Bottom Navigation Bar (*Discover*, *My Tickets*, *Profile*, *Organizer* tab, and *Users* tab for Super Admin).
  * `redirect` logic to guard authenticated routes and restrict organizer/super-admin screens.

**Milestone:** Users can register, log in, stay signed in securely, and see role-appropriate navigation tabs.

---

## Phase 3: Event Discovery & Management (Full CRUD)
**Goal:** Implement the core event browsing, searching, and organizer CRUD workflows.

* [x] Define `Event` entity, `Category` enum, and `EventDto` with `json_serializable` code generation.
* [x] Create `EventRepository` interface and `EventRepositoryImpl` connected to your REST API via `Dio`.
* [x] Build the **Event Feed Page** with pull-to-refresh, search bar, and category/date filters.
* [x] Build the **Event Details Page** displaying venue, time, description, and live remaining seat count.
* [x] Build the **Create / Edit Event Page** for organizers with input validation and delete/cancel confirmation dialogs.

**Milestone:** Organizers can create, edit, and cancel events; attendees can browse, search, and filter them.

---

## Phase 4: Ticket Booking & QR Code System
**Goal:** Enable one-tap ticket booking, QR generation, and real-time door scanning.

* [x] Define `Ticket` entity, `CheckInStatus` enum (`booked`, `checkedIn`, `cancelled`), and `TicketDto`.
* [x] Implement one-tap **Book Ticket** and **Cancel Booking** actions with seat-count updates.
* [x] Build the **My Tickets Page** showing upcoming and past reservations.
* [x] Build the **Ticket QR Page** using `qr_flutter` to render a unique QR code for each booked ticket.
* [x] Build the **Organizer Scanner Page** using `mobile_scanner` to scan attendee QR codes at the door.
* [x] Add duplicate-scan prevention and a live check-in progress bar on the Organizer Dashboard.

**Milestone:** An attendee can book a ticket, display its QR code, and an organizer can scan it with a second phone to check them in.

---

## Phase 5: Offline-First Storage & Network Resiliency
**Goal:** Make the app reliable with zero internet and resilient against server errors.

* [x] Set up `sqflite` (`local_db.dart`) with tables for `events`, `tickets`, and `outbox`.
* [x] Update repositories to read from SQLite first (Offline-First) so booked tickets and QR codes load with no internet.
* [x] Implement atomic writes (`db.transaction`) to save offline check-ins/bookings to the `outbox` table with a unique `op_id`.
* [x] Add `connectivity_plus` and `workmanager` (`outbox_service.dart`) to automatically sync queued operations when internet returns.
* [x] Add an `OfflineBanner` widget to indicate cached data and pending sync items.
* [x] Add `RetryInterceptor` (exponential backoff + jitter), `CircuitBreakerInterceptor`, and SSL certificate pinning to `Dio`.

**Milestone:** The app works in Airplane Mode—tickets open offline, offline scans queue safely, and data syncs automatically once reconnected.

---

## Phase 6: Native Hardware, Deep Linking & Localization
**Goal:** Integrate device hardware features and polish the user experience.

* [x] Add `image_picker` and `permission_handler` so organizers can upload event banners and users can update profile photos.
* [x] Configure `go_router` **Deep Linking** so sharing `/events/:id` opens that exact event inside the app.
* [x] Finalize multi-language translations (English LTR + Kurdish/Arabic RTL) and verify layout mirroring.
* [x] Audit UI performance: add `const` constructors, `ValueKey` on lists, and check for layout overflows.

**Milestone:** All Basic and Extra features are complete and polished.

---

## Phase 7: Testing, Documentation & Final Demo Prep
**Goal:** Verify reliability, fix edge cases, and prepare for grading/presentation.

* [x] Write unit tests for `RetryInterceptor` and `CircuitBreakerInterceptor` using `http_mock_adapter` (simulating `503` and `429` errors).
* [ ] Test offline-to-online sync on a physical Android/iOS device using Airplane Mode. *(Manual check — follow [eventpass_demo_script.md](eventpass_demo_script.md); automated outbox sync tests pass.)*
* [x] Verify no sensitive tokens are printed in logs (`LogInterceptor` redaction check).
* [x] Prepare a 2-phone live demo script:
  1. Organizer creates an event with a camera banner photo.
  2. Attendee books a ticket and opens the QR code in Airplane Mode.
  3. Organizer opens the QR scanner and scans the attendee in.