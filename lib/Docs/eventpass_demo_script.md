# EventPass: 2-Phone Live Demo Script & Verification Guide

Use this script for grading, presentations, and final physical-device Airplane Mode verification.

---

## Pre-Demo Setup (5 minutes before)

1. **Connect your laptop and both phones to the same Wi-Fi hotspot** (disable VPNs/client isolation).
2. **Find your laptop's Wi-Fi IPv4 address** (`ipconfig` on Windows, e.g. `192.168.1.42`).
3. **Start the FastAPI backend** (from `backend/`):
   - PowerShell:
     ```powershell
     .\.venv\Scripts\uvicorn.exe app.main:app --reload --host 0.0.0.0 --port 8000
     ```
   - Git Bash:
     ```bash
     ./.venv/Scripts/uvicorn.exe app.main:app --reload --host 0.0.0.0 --port 8000
     ```
   - Confirm in browser: `http://<YOUR_PC_IP>:8000/health` returns `{"status":"ok","service":"EventPass API","database":"ok"}`.
4. **Install/run Flutter on both phones** (pointing to your laptop IP):
   ```powershell
   flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:8000/v1
   ```
5. **Demo accounts** (already seeded by `backend/seed.py`):
   - **Super Admin (User Management Dashboard at `/dashboard`):** `admin@eventpass.dev` / `SuperAdmin123!`
   - **Phone 1 (Organizer):** `organizer@eventpass.dev` / `Organizer123!` (created/managed via the Super Admin dashboard)
   - **Phone 2 (Attendee):** `attendee@eventpass.dev` / `Attendee123!` (or self-register as an Attendee in the app)

---

## Live 2-Phone Demo Script

### Scene 1 — Organizer creates an event with a camera banner photo (Phone 1)
1. Sign in as **Organizer** (`organizer@eventpass.dev`).
   - *Point out:* Role-based navigation shows the extra **Organizer** tab (4 tabs total).
2. Open **Organizer** tab → tap **Create Event**.
3. Fill in title, category (*Tech* or *Workshops*), venue, start time, capacity (e.g., `20`), and description.
4. Tap **Camera** inside the *Event banner photo* card, grant camera permission, capture a photo, and watch it upload to `POST /v1/uploads` and preview inline.
5. Tap **Publish Event**.
   - *Verify:* The new event appears on the Organizer Dashboard with `0 / 20 checked in`.

### Scene 2 — Attendee books a ticket & opens the QR pass in Airplane Mode (Phone 2)
1. Sign in as **Attendee** (`attendee@eventpass.dev`).
   - *Point out:* Only 3 tabs (*Discover*, *My Tickets*, *Profile*) — `/organizer` is route-guarded.
2. Pull-to-refresh **Discover** (or search/filter by category) and open the new event.
   - *Bonus:* Tap the **Share** icon in the AppBar to copy the `/events/:id` deep link.
3. Tap **Book Ticket** — watch remaining seats drop immediately from `20` to `19`.
4. Tap **View QR** from the SnackBar (or go to **My Tickets** → **View QR**).
5. **Enable Airplane Mode** on Phone 2.
6. Navigate back to **Discover**, then re-open **My Tickets** → **View QR**.
   - *Verify:* The **Offline Banner** appears, and the ticket + unique high-contrast QR code still load instantly from SQLite (`local_db.dart`).

### Scene 3 — Organizer opens scanner & scans attendee in (Phone 1)
1. On Phone 1 (Organizer), tap **Scan QR** on the event card (or AppBar).
2. Point Phone 1's camera at Phone 2's QR code.
   - *Verify:* Green **Checked In!** banner displays the attendee's name and event title.
4. **Scan the exact same QR code a second time.**
   - *Verify:* Amber **Already Checked In** banner blocks the duplicate scan and shows the original check-in timestamp.
5. Return to the **Organizer Dashboard**.
   - *Verify:* Live check-in progress bar updates to **`1 / 1 checked in (100%)`**.

### Bonus Scene 4 — Offline Scan Queue & Automatic Background Sync
1. Turn **Airplane Mode ON** on Phone 1 while keeping the QR scanner open.
2. Scan a freshly booked attendee ticket (must already be cached on Phone 1).
   - *Verify:* Scan is saved atomically to the SQLite `outbox` table with a unique `op_id`; the **Offline Banner** shows `Pending sync: 1`.
3. Turn **Airplane Mode OFF** on Phone 1.
   - *Verify:* `connectivity_plus` detects reconnection and automatically replays the queued check-in with `X-Op-Id` (or tap **Sync** on the banner). The server deduplicates safely and `Pending sync` clears to `0`.

### Bonus Scene 5 — Dark Mode & LTR/RTL Localization
1. Open **Profile** on either phone.
2. Toggle **Light / Dark** theme (verify QR frame stays pure white for scannability in Dark Mode).
3. Switch language: **English (LTR)** → **کوردی (RTL)** → **العربية (RTL)**.
   - *Verify:* Navigation, icons, cards, and form alignment mirror cleanly.

---

## Physical-Device Airplane Mode Checklist

- [ ] Booked ticket QR code opens cleanly in Airplane Mode after app restart.
- [ ] Offline banner displays cached-data notice and pending outbox count.
- [ ] Offline QR scan queues safely in `outbox` and prevents duplicate offline scans.
- [ ] Reconnecting Wi-Fi automatically syncs queued ops and clears `Pending sync`.
- [ ] Debug logs show `<REDACTED>` for `Authorization` and no plaintext tokens.

## Troubleshooting

| Issue | Fix |
| :--- | :--- |
| Phone cannot reach `http://<PC_IP>:8000` | Allow TCP port `8000` inbound in Windows Defender Firewall and confirm `--host 0.0.0.0`. |
| Android blocks plain `http://` | Add `android:usesCleartextTraffic="true"` only inside `android/app/src/debug/AndroidManifest.xml` (do not ship cleartext in release builds). |
| Emulator can't reach `localhost` | Use `http://10.0.2.2:8000/v1` for Android Emulator; use `http://localhost:8000/v1` for Edge/Web & iOS Simulator. |
| Camera unavailable on emulator/web | Tap the **keyboard icon** in the Door Scanner AppBar to enter the `EP:...` ticket code manually. |
