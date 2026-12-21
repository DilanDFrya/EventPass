# EventPass: Complete Features Specification

**Project Title:** EventPass: A Cross-Platform Mobile Application for Event Discovery and QR-Based Digital Ticketing

This document outlines every feature included in **EventPass**, grouped into **Basic Features** (core mobile app requirements) and **Extra Features** (advanced technical standouts).

---

## 1. Basic Features (Core Functionality)

### 1.1 Authentication & Role-Based Access
* **Attendee Self-Registration & Login:** Public registration in the mobile app creates **Attendee** accounts only. All roles sign in securely using email and password.
* **Role Separation (Attendee vs. Organizer vs. Super Admin):** Automatically adapts the interface and permissions based on the user's role:
  * **Attendee:** Registers and logs in via the mobile app to browse events, book tickets, view their ticket wallet, and cancel bookings.
  * **Organizer:** Created and managed by the Super Admin through the User Management Dashboard; logs in to create, edit, and cancel events, view live attendance stats, and scan tickets at the door.
  * **Super Admin:** Uses the **User Management Dashboard** (`/dashboard` web UI and `/admin` tab) strictly to manage users—creating Organizer accounts, updating user roles, and deleting accounts.
* **Secure Session Management:** Stores JWT access and refresh tokens in platform-backed secure storage (Android Keystore / iOS Keychain) and automatically redirects unauthenticated users to the login screen.

### 1.2 Event Discovery & Management (Full CRUD)
* **Event Feed:** Displays a scrollable list of upcoming campus seminars, workshops, and local meetups with cover images, dates, venues, and remaining seat counts.
* **Search & Filtering:** Lets users search events by keyword and filter them by category (*Tech*, *Sports*, *Workshops*, *Seminars*), date, or seat availability.
* **Event Details Page:** Shows the full description, organizer info, venue location, time, and a one-tap "Book Ticket" button.
* **Organizer Event CRUD:** Enables organizers to create new events (with form validation), update event details (venue, time, capacity), or cancel an event.

### 1.3 Ticket Booking & Management
* **One-Tap Booking:** Attendees can reserve a seat for an event, instantly reducing the available seat count.
* **My Tickets List:** A dedicated tab displaying all of the user's upcoming and past booked tickets.
* **Booking Cancellation:** Allows attendees to cancel their reservation, freeing up the seat for other students.

### 1.4 Navigation & App Preferences
* **Persistent Bottom Navigation:** Smoothly switches between main tabs (*Discover*, *My Tickets*, *Profile*, plus *Organizer Dashboard* for organizers and *Users* for super admins) while preserving navigation state.
* **Profile Management:** Users can view and edit their profile details (name, department, profile photo) and log out cleanly.

---

## 2. Extra Features (Advanced & A+ Standouts)

### 2.1 QR Code Ticketing & Real-Time Door Scanner
* **Unique QR Code Generation:** Every booked ticket automatically generates a unique, scannable QR code tied to the ticket ID and user.
* **In-App Camera QR Scanner:** Organizers use their phone's camera inside the app to scan attendees' QR codes at the event entrance.
* **Duplicate-Scan Prevention:** Once scanned, a ticket is immediately marked as **Checked In** so it cannot be reused or shared to let multiple people in.

### 2.2 Offline-First Ticket Wallet & Durable Sync
* **Offline Ticket Access:** All booked events and QR codes are cached locally in SQLite so attendees can open and show their tickets at the door with zero internet connection.
* **Offline Outbox Queue:** If an organizer scans tickets or a user makes changes while offline, actions are saved atomically to a local `outbox` table with a unique `op_id`.
* **Automatic Background Sync:** Detects when internet connectivity returns and automatically pushes queued check-ins and bookings to the server in the background without losing data.
* **Offline Status Banner:** Clearly informs the user when they are viewing cached data or have pending changes waiting to sync.

### 2.3 Network Resiliency & Security
* **Automatic Token Refresh:** Intercepts `401 Unauthorized` responses, refreshes the expired access token silently, and replays the failed request.
* **Smart Retries & Circuit Breaker:** Automatically retries temporary network failures (`503`, timeouts) using exponential backoff with jitter, and pauses requests during a server outage to save battery and prevent app freezes.
* **Certificate Pinning:** Validates the server's SSL/TLS certificate to protect API traffic against man-in-the-middle (MITM) attacks.

### 2.4 Native Hardware Integration
* **Camera & Gallery Uploads:** Lets organizers capture or pick event banner photos and allows users to upload profile pictures directly from their device.

### 2.5 Deep Linking & Organizer Analytics
* **Shareable Event Deep Links:** Sharing an event URL (e.g., `/events/42`) via WhatsApp or SMS opens that exact event screen directly inside the EventPass app.
* **Live Capacity & Check-In Dashboard:** Gives organizers a real-time seat counter (e.g., *45 / 50 seats booked*) and a check-in progress bar showing how many attendees have arrived.

### 2.6 Multi-Language (LTR/RTL) & Dark Mode
* **Localization Support:** Full support for switching between English (LTR) and Kurdish/Arabic (RTL) with automatic layout mirroring.
* **Persistent Theme Toggle:** Users can switch between Light Mode and Dark Mode, with their preference saved locally across app restarts.