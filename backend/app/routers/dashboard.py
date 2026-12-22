from fastapi import APIRouter
from fastapi.responses import HTMLResponse

router = APIRouter(tags=['Dashboard'])

_DASHBOARD_HTML = """<!DOCTYPE html>
<html lang="en" data-theme="dark">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>EventPass • Super Admin Console</title>
  <style>
    :root {
      --bg: #f8fafc;
      --surface: #ffffff;
      --surface-2: #f1f5f9;
      --surface-hover: #e2e8f0;
      --border: #e2e8f0;
      --text: #0f172a;
      --muted: #64748b;
      --primary: #4f46e5;
      --primary-hover: #4338ca;
      --primary-soft: rgba(79,70,229,0.08);
      --success: #059669;
      --success-soft: rgba(16,185,129,0.12);
      --warn: #d97706;
      --warn-soft: rgba(245,158,11,0.12);
      --danger: #dc2626;
      --danger-soft: rgba(239,68,68,0.10);
      --shadow: 0 1px 2px rgba(15,23,42,0.05);
      --shadow-lg: 0 16px 32px rgba(15,23,42,0.12);
    }

    html[data-theme="dark"] {
      --bg: #090d16;
      --surface: #111827;
      --surface-2: #1f2937;
      --surface-hover: #374151;
      --border: #1f2937;
      --text: #f9fafb;
      --muted: #9ca3af;
      --primary: #6366f1;
      --primary-hover: #4f46e5;
      --primary-soft: rgba(99,102,241,0.14);
      --success: #34d399;
      --success-soft: rgba(16,185,129,0.14);
      --warn: #fbbf24;
      --warn-soft: rgba(245,158,11,0.14);
      --danger: #f87171;
      --danger-soft: rgba(239,68,68,0.14);
      --shadow: none;
      --shadow-lg: 0 20px 40px rgba(0,0,0,0.45);
    }

    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: "Segoe UI", system-ui, -apple-system, BlinkMacSystemFont, Roboto, Arial, sans-serif;
      background-color: var(--bg);
      color: var(--text);
      min-height: 100vh;
      transition: background-color 0.2s ease, color 0.2s ease;
    }
    button, input, select { font-family: inherit; }

    .container { max-width: 1180px; margin: 0 auto; padding: 24px 20px 64px; }

    /* Header */
    .topbar {
      display: flex; align-items: center; justify-content: space-between;
      gap: 16px; margin-bottom: 24px; flex-wrap: wrap;
      padding: 14px 18px;
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 18px;
      box-shadow: var(--shadow);
    }
    .brand { display: flex; align-items: center; gap: 14px; }
    .logo {
      width: 40px; height: 40px; border-radius: 10px;
      background: var(--primary);
      color: #fff; display: grid; place-items: center;
      flex-shrink: 0;
    }
    .title-row { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
    h1 { margin: 0; font-size: 18px; font-weight: 800; letter-spacing: -0.015em; line-height: 1.2; }
    .console-pill {
      display: inline-flex; align-items: center; gap: 5px;
      font-size: 11px; font-weight: 700; padding: 3px 10px; border-radius: 999px;
      background: var(--primary-soft); color: var(--primary);
      border: 1px solid rgba(99,102,241,0.22);
    }
    .subtitle { margin: 4px 0 0; color: var(--muted); font-size: 13px; line-height: 1.3; }
    .topbar-actions { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }

    /* Cards */
    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 18px;
      padding: 20px;
      box-shadow: var(--shadow);
      transition: background-color 0.2s ease, border-color 0.2s ease;
    }

    /* Login */
    .login-shell {
      min-height: calc(100vh - 88px);
      display: flex; align-items: center; justify-content: center;
      padding: 16px 0;
    }
    .login-card { width: 100%; max-width: 450px; padding: 28px; }
    .login-head {
      display: flex; align-items: center; justify-content: space-between;
      gap: 12px; margin-bottom: 22px;
    }
    .login-card h1 { font-size: 17px; white-space: nowrap; }
    .console-pill { white-space: nowrap; }
    .password-wrap { position: relative; }
    .password-wrap input { padding-right: 40px; }
    .password-toggle {
      position: absolute; right: 8px; top: 50%; transform: translateY(-50%);
      border: 0; background: transparent; color: var(--muted);
      cursor: pointer; padding: 4px 6px; border-radius: 6px;
      display: inline-flex; align-items: center; justify-content: center;
    }
    .password-toggle:hover { color: var(--text); background: var(--surface-hover); }
    .login-footer {
      margin-top: 16px; padding-top: 14px; border-top: 1px solid var(--border);
      font-size: 12px; color: var(--muted); text-align: center;
    }

    /* Inputs & Buttons */
    .field { margin-bottom: 14px; }
    label {
      display: block; font-size: 12px; color: var(--muted);
      margin-bottom: 6px; font-weight: 600;
    }
    input, select {
      width: 100%; padding: 10px 12px; border-radius: 8px;
      border: 1px solid var(--border); background: var(--surface); color: var(--text);
      font-size: 14px; outline: none; transition: border-color 0.15s, box-shadow 0.15s;
    }
    input:focus, select:focus {
      border-color: var(--primary);
      box-shadow: 0 0 0 3px var(--primary-soft);
    }
    input:disabled { opacity: 0.65; cursor: not-allowed; }

    .btn {
      border: 1px solid transparent; border-radius: 8px; padding: 8px 14px; font-weight: 600;
      font-size: 13.5px; cursor: pointer; display: inline-flex; align-items: center;
      justify-content: center; gap: 7px; transition: background-color 0.15s, border-color 0.15s;
    }
    .btn-primary {
      background: var(--primary);
      color: #fff;
    }
    .btn-primary:hover { background: var(--primary-hover); }
    .btn-ghost {
      background: var(--surface); color: var(--text);
      border-color: var(--border);
    }
    .btn-ghost:hover { background: var(--surface-2); }
    .btn-signout { transition: background-color 0.15s, border-color 0.15s, color 0.15s; }
    .btn-signout:hover {
      background: var(--danger-soft);
      border-color: var(--danger);
      color: var(--danger);
    }
    .btn-danger {
      background: var(--danger-soft); color: var(--danger);
      border: 1px solid transparent;
    }
    .btn-danger:hover { border-color: var(--danger); }
    .btn-danger-solid { background: var(--danger); color: #fff; }
    .btn-sm { padding: 7px 11px; font-size: 12px; border-radius: 9px; }
    .btn-icon { padding: 8px 10px; }
    .btn-circle {
      width: 36px;
      height: 36px;
      padding: 0;
      border-radius: 999px;
      background: var(--surface-2);
      border: 1px solid var(--border);
      color: var(--muted);
    }
    .btn-circle:hover {
      color: var(--text);
      background: var(--surface);
      box-shadow: 0 1px 2px rgba(0,0,0,0.08);
    }
    @keyframes spinOnce {
      from { transform: rotate(0deg); }
      to { transform: rotate(360deg); }
    }
    .btn-circle.spinning svg {
      animation: spinOnce 0.45s cubic-bezier(0.2, 0.8, 0.2, 1);
    }

    /* Segmented Theme Switch */
    .theme-switch {
      position: relative;
      display: inline-flex;
      align-items: center;
      padding: 3px;
      border-radius: 999px;
      background: var(--surface-2);
      border: 1px solid var(--border);
      gap: 2px;
      flex-shrink: 0;
    }
    .theme-switch::before {
      content: "";
      position: absolute;
      top: 3px;
      left: 3px;
      width: 28px;
      height: 28px;
      border-radius: 999px;
      background: var(--surface);
      border: 1px solid var(--border);
      box-shadow: 0 1px 2px rgba(0,0,0,0.08);
      transition: transform 0.22s cubic-bezier(0.2, 0.8, 0.2, 1);
      pointer-events: none;
    }
    html[data-theme="dark"] .theme-switch::before {
      transform: translateX(30px);
    }
    .theme-opt {
      position: relative;
      z-index: 1;
      border: 0;
      background: transparent;
      color: var(--muted);
      width: 28px;
      height: 28px;
      border-radius: 999px;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      cursor: pointer;
      transition: color 0.18s ease;
    }
    .theme-opt:hover { color: var(--text); }
    .theme-opt.active[data-set-theme="light"] { color: #d97706; }
    .theme-opt.active[data-set-theme="dark"] { color: #818cf8; }

    /* Stats */
    .stats {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(210px, 1fr));
      gap: 14px;
      margin-bottom: 20px;
    }
    .stat-card { display: flex; align-items: center; justify-content: space-between; gap: 12px; }
    .stat-label { font-size: 12px; color: var(--muted); font-weight: 600; }
    .stat-val { font-size: 28px; font-weight: 800; margin-top: 4px; letter-spacing: -0.02em; }
    .stat-icon {
      width: 44px; height: 44px; border-radius: 13px; display: grid; place-items: center;
      font-size: 20px; font-weight: 700; flex-shrink: 0;
    }

    .card-header {
      display: flex; align-items: center; justify-content: space-between;
      gap: 12px; flex-wrap: wrap;
      margin-bottom: 16px; padding-bottom: 14px;
      border-bottom: 1px solid var(--border);
    }
    .card-title { margin: 0; font-size: 16px; font-weight: 700; }
    .card-subtitle { margin: 2px 0 0; font-size: 12.5px; color: var(--muted); }
    .card-actions { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }

    /* Toolbar & Filter Pills */
    .toolbar {
      display: flex; gap: 12px; flex-wrap: wrap; align-items: center;
      justify-content: space-between; margin-bottom: 16px;
    }
    .search-wrap { position: relative; flex: 1; min-width: 240px; }
    .search-wrap svg {
      position: absolute; left: 12px; top: 50%; transform: translateY(-50%);
      color: var(--muted); pointer-events: none;
    }
    .search-wrap input { padding-left: 36px; }

    .pills {
      display: inline-flex; gap: 4px; flex-wrap: wrap;
      padding: 4px; border-radius: 10px;
      background: var(--surface-2); border: 1px solid var(--border);
    }
    .pill {
      padding: 6px 12px; border-radius: 7px; font-size: 12.5px; font-weight: 600;
      border: 0; background: transparent; color: var(--muted);
      cursor: pointer; transition: background-color 0.15s ease, color 0.15s ease;
    }
    .pill:hover { color: var(--text); }
    .pill.active {
      background: var(--surface); color: var(--text);
      box-shadow: 0 1px 2px rgba(0,0,0,0.08);
    }

    /* Table */
    table { width: 100%; border-collapse: collapse; }
    th, td {
      text-align: left; padding: 13px 12px;
      border-bottom: 1px solid var(--border); font-size: 14px; vertical-align: middle;
    }
    th {
      color: var(--muted); font-size: 11.5px; text-transform: uppercase;
      letter-spacing: 0.05em; font-weight: 700;
    }
    tbody tr { transition: background-color 0.12s ease; }
    tbody tr:hover { background: var(--surface-2); }
    tbody tr:last-child td { border-bottom: 0; }

    .user-cell { display: flex; align-items: center; gap: 11px; }
    .avatar {
      width: 36px; height: 36px; border-radius: 11px;
      display: grid; place-items: center; font-weight: 800; font-size: 13px; flex-shrink: 0;
      overflow: hidden;
    }
    .avatar img {
      width: 100%; height: 100%; object-fit: cover; display: block;
    }
    .user-name { font-weight: 700; }
    .user-email { font-size: 12.5px; color: var(--muted); }

    .badge {
      display: inline-flex; align-items: center; gap: 6px;
      padding: 4px 10px; border-radius: 999px; font-size: 12px; font-weight: 700;
    }
    .badge-dot { width: 6px; height: 6px; border-radius: 50%; background: currentColor; }
    .badge-super_admin { background: var(--warn-soft); color: var(--warn); }
    .badge-organizer { background: var(--primary-soft); color: var(--primary); }
    .badge-attendee { background: var(--success-soft); color: var(--success); }

    .empty-state {
      text-align: center; padding: 40px 16px; color: var(--muted); font-size: 14px;
    }
    .error-banner {
      background: var(--danger-soft); color: var(--danger);
      border: 1px solid rgba(239,68,68,0.28);
      padding: 10px 12px; border-radius: 11px; font-size: 13px; margin-bottom: 14px;
    }
    .input-invalid {
      border-color: var(--danger) !important;
      box-shadow: 0 0 0 3px var(--danger-soft) !important;
    }
    .field-error {
      color: var(--danger);
      font-size: 12px;
      font-weight: 500;
      margin-top: 5px;
      display: flex;
      align-items: center;
      gap: 5px;
    }
    .hidden { display: none !important; }

    /* Modal */
    .modal-backdrop {
      position: fixed; inset: 0; background: rgba(2,6,23,0.65);
      backdrop-filter: blur(6px);
      display: grid; place-items: center; padding: 16px; z-index: 50;
    }
    .modal { width: 100%; max-width: 450px; box-shadow: var(--shadow-lg); }
    .modal-header {
      display: flex; align-items: center; justify-content: space-between; margin-bottom: 16px;
    }
    .modal-header h2 { margin: 0; font-size: 18px; font-weight: 800; }
    .actions { display: flex; gap: 8px; justify-content: flex-end; margin-top: 18px; }

    /* Custom Role Dropdown */
    .custom-select { position: relative; }
    .select-trigger {
      width: 100%;
      padding: 10px 12px;
      border-radius: 8px;
      border: 1px solid var(--border);
      background: var(--surface);
      color: var(--text);
      font-size: 14px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      cursor: pointer;
      transition: border-color 0.15s, box-shadow 0.15s;
    }
    .select-trigger:focus, .custom-select.open .select-trigger {
      outline: none;
      border-color: var(--text);
    }
    .select-value { display: inline-flex; align-items: center; gap: 8px; font-weight: 500; }
    .select-chevron { color: var(--muted); transition: transform 0.18s ease; }
    .custom-select.open .select-chevron { transform: rotate(180deg); }
    .select-menu {
      position: absolute;
      top: calc(100% + 6px);
      left: 0;
      right: 0;
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 10px;
      box-shadow: var(--shadow-lg);
      padding: 6px;
      z-index: 30;
      animation: menuFadeIn 0.14s ease-out;
    }
    @keyframes menuFadeIn {
      from { opacity: 0; transform: translateY(-4px); }
      to { opacity: 1; transform: translateY(0); }
    }
    .select-option {
      width: 100%;
      border: 0;
      background: transparent;
      color: var(--text);
      padding: 9px 10px;
      border-radius: 7px;
      font-size: 13.5px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 10px;
      text-align: left;
      cursor: pointer;
      transition: background-color 0.12s ease;
    }
    .select-option:hover { background: var(--surface-2); }
    .select-option.selected { background: var(--surface-2); }
    .select-opt-left { display: flex; align-items: center; gap: 10px; }
    .select-opt-icon {
      width: 30px; height: 30px; border-radius: 7px;
      background: var(--surface-2); border: 1px solid var(--border);
      color: var(--muted); display: grid; place-items: center; flex-shrink: 0;
    }
    .select-option.selected .select-opt-icon {
      color: var(--text); background: var(--surface);
    }
    .select-opt-title { font-weight: 600; font-size: 13.5px; line-height: 1.25; }
    .select-opt-desc { font-size: 11.5px; color: var(--muted); margin-top: 2px; line-height: 1.2; }
    .select-check { color: var(--primary); flex-shrink: 0; }

    /* Toast */
    .toast {
      position: fixed; bottom: 24px; right: 24px; z-index: 60;
      background: var(--surface); color: var(--text);
      border: 1px solid var(--border); border-left: 4px solid var(--primary);
      padding: 12px 16px; border-radius: 12px; box-shadow: var(--shadow-lg);
      font-size: 13.5px; font-weight: 600;
    }
  </style>
</head>
<body>
  <div class="container">
    <!-- Login View -->
    <div id="loginView" class="login-shell">
      <div class="card login-card">
        <div class="login-head">
          <div class="brand">
            <div class="logo" aria-hidden="true">
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path>
                <path d="m9 12 2 2 4-4"></path>
              </svg>
            </div>
            <div>
              <div class="title-row">
                <h1>EventPass Admin</h1>
                <span class="console-pill">Super Admin</span>
              </div>
              <p class="subtitle">User &amp; Organizer Console</p>
            </div>
          </div>
          <div class="theme-switch" role="group" aria-label="Theme">
            <button class="theme-opt" type="button" data-set-theme="light" title="Light Mode" aria-label="Light Mode">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="4"></circle><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"></path></svg>
            </button>
            <button class="theme-opt" type="button" data-set-theme="dark" title="Dark Mode" aria-label="Dark Mode">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"></path></svg>
            </button>
          </div>
        </div>
        <div id="loginError" class="error-banner hidden"></div>
        <form id="loginForm" novalidate>
          <div class="field">
            <label>Super Admin Email</label>
            <input id="loginEmail" type="email" required placeholder="admin@eventpass.dev" />
            <div id="loginEmailError" class="field-error hidden"></div>
          </div>
          <div class="field">
            <label>Password</label>
            <div class="password-wrap">
              <input id="loginPassword" type="password" required placeholder="Enter your password" />
              <button type="button" id="togglePasswordBtn" class="password-toggle" aria-label="Show password">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"></path>
                  <circle cx="12" cy="12" r="3"></circle>
                </svg>
              </button>
            </div>
            <div id="loginPasswordError" class="field-error hidden"></div>
          </div>
          <button type="submit" class="btn btn-primary" style="width:100%; margin-top:6px; padding:10px 16px;">Sign In</button>
        </form>
        <div class="login-footer">Restricted to Super Admin accounts</div>
      </div>
    </div>

    <!-- Main Dashboard View -->
    <div id="appView" class="hidden">
      <header class="topbar">
        <div class="brand">
          <div class="logo" aria-hidden="true">
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path>
              <path d="m9 12 2 2 4-4"></path>
            </svg>
          </div>
          <div>
            <div class="title-row">
              <h1>User Management Dashboard</h1>
              <span class="console-pill">Super Admin</span>
            </div>
            <p class="subtitle" id="adminIdentity">Signed in as admin@eventpass.dev</p>
          </div>
        </div>
        <div class="topbar-actions">
          <div class="theme-switch" role="group" aria-label="Theme">
            <button class="theme-opt" type="button" data-set-theme="light" title="Light Mode" aria-label="Light Mode">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="4"></circle><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"></path></svg>
            </button>
            <button class="theme-opt" type="button" data-set-theme="dark" title="Dark Mode" aria-label="Dark Mode">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"></path></svg>
            </button>
          </div>
          <button id="logoutBtn" class="btn btn-ghost btn-signout" type="button">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"></path><polyline points="16 17 21 12 16 7"></polyline><line x1="21" y1="12" x2="9" y2="12"></line></svg>
            Sign Out
          </button>
        </div>
      </header>

      <section class="stats">
        <div class="card stat-card">
          <div>
            <div class="stat-label">Total Users</div>
            <div class="stat-val" id="statTotal">0</div>
          </div>
          <div class="stat-icon" style="background:var(--primary-soft); color:var(--primary);">U</div>
        </div>
        <div class="card stat-card">
          <div>
            <div class="stat-label">Organizers</div>
            <div class="stat-val" id="statOrganizers">0</div>
          </div>
          <div class="stat-icon" style="background:var(--primary-soft); color:var(--primary);">O</div>
        </div>
        <div class="card stat-card">
          <div>
            <div class="stat-label">Attendees</div>
            <div class="stat-val" id="statAttendees">0</div>
          </div>
          <div class="stat-icon" style="background:var(--success-soft); color:var(--success);">A</div>
        </div>
        <div class="card stat-card">
          <div>
            <div class="stat-label">Super Admins</div>
            <div class="stat-val" id="statAdmins">0</div>
          </div>
          <div class="stat-icon" style="background:var(--warn-soft); color:var(--warn);">S</div>
        </div>
      </section>

      <section class="card">
        <div class="card-header">
          <div>
            <h2 class="card-title">Users Directory</h2>
            <p class="card-subtitle">Manage Organizer and Attendee accounts</p>
          </div>
          <div class="card-actions">
            <button id="refreshBtn" class="btn btn-circle" type="button" title="Refresh users" aria-label="Refresh users">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><polyline points="23 4 23 10 17 10"></polyline><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"></path></svg>
            </button>
            <button id="createUserBtn" class="btn btn-primary" type="button">+ New User / Organizer</button>
          </div>
        </div>
        <div class="toolbar">
          <div class="search-wrap">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
              <circle cx="11" cy="11" r="8"></circle>
              <path d="m21 21-4.3-4.3"></path>
            </svg>
            <input id="searchInput" type="search" placeholder="Search by name, email, or department..." />
          </div>
          <div class="pills" id="rolePills">
            <button type="button" class="pill active" data-role="">All</button>
            <button type="button" class="pill" data-role="organizer">Organizers</button>
            <button type="button" class="pill" data-role="attendee">Attendees</button>
            <button type="button" class="pill" data-role="super_admin">Super Admins</button>
          </div>
        </div>

        <div id="tableError" class="error-banner hidden"></div>

        <div style="overflow-x:auto;">
          <table>
            <thead>
              <tr>
                <th>User</th>
                <th>Department</th>
                <th>Role</th>
                <th style="text-align:right;">Actions</th>
              </tr>
            </thead>
            <tbody id="usersBody"></tbody>
          </table>
          <div id="emptyState" class="empty-state hidden">No users match the current filter.</div>
        </div>
      </section>
    </div>
  </div>

  <!-- Create / Edit User Modal -->
  <div id="userModal" class="modal-backdrop hidden">
    <div class="card modal">
      <div class="modal-header">
        <h2 id="modalTitle">Create User</h2>
        <button type="button" id="closeModalIconBtn" class="btn btn-ghost btn-sm">✕</button>
      </div>
      <div id="modalError" class="error-banner hidden"></div>
      <form id="userForm" novalidate>
        <input id="editUserId" type="hidden" />
        <div class="field">
          <label>Full Name</label>
          <input id="userName" type="text" required minlength="2" placeholder="Enter full name" />
          <div id="userNameError" class="field-error hidden"></div>
        </div>
        <div class="field">
          <label>Email</label>
          <input id="userEmail" type="email" required placeholder="user@eventpass.dev" />
          <div id="userEmailError" class="field-error hidden"></div>
        </div>
        <div class="field">
          <label>Role</label>
          <input id="userRole" type="hidden" value="organizer" />
          <div id="roleDropdown" class="custom-select">
            <button type="button" id="roleTrigger" class="select-trigger" aria-haspopup="listbox" aria-expanded="false">
              <span class="select-value">
                <span id="roleTriggerIcon" style="display:inline-flex; color:var(--muted);"></span>
                <span id="roleTriggerLabel">Organizer</span>
              </span>
              <svg class="select-chevron" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"></polyline></svg>
            </button>
            <div id="roleMenu" class="select-menu hidden" role="listbox">
              <button type="button" class="select-option selected" data-role-value="organizer">
                <span class="select-opt-left">
                  <span class="select-opt-icon">
                    <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect><line x1="16" y1="2" x2="16" y2="6"></line><line x1="8" y1="2" x2="8" y2="6"></line><line x1="3" y1="10" x2="21" y2="10"></line></svg>
                  </span>
                  <span>
                    <div class="select-opt-title">Organizer</div>
                    <div class="select-opt-desc">Create events &amp; scan attendee QR passes</div>
                  </span>
                </span>
                <svg class="select-check" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
              </button>
              <button type="button" class="select-option" data-role-value="attendee">
                <span class="select-opt-left">
                  <span class="select-opt-icon">
                    <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path><circle cx="12" cy="7" r="4"></circle></svg>
                  </span>
                  <span>
                    <div class="select-opt-title">Attendee</div>
                    <div class="select-opt-desc">Discover campus events &amp; book tickets</div>
                  </span>
                </span>
                <svg class="select-check hidden" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
              </button>
              <button type="button" class="select-option" data-role-value="super_admin">
                <span class="select-opt-left">
                  <span class="select-opt-icon">
                    <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path></svg>
                  </span>
                  <span>
                    <div class="select-opt-title">Super Admin</div>
                    <div class="select-opt-desc">Manage users, roles &amp; organizer access</div>
                  </span>
                </span>
                <svg class="select-check hidden" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
              </button>
            </div>
          </div>
        </div>
        <div class="field">
          <label>Department (optional)</label>
          <input id="userDept" type="text" placeholder="e.g. Computer Science" />
        </div>
        <div class="field">
          <label id="passwordLabel">Password</label>
          <div class="password-wrap">
            <input id="userPassword" type="password" minlength="6" placeholder="Minimum 6 characters" />
            <button type="button" id="toggleUserPasswordBtn" class="password-toggle" aria-label="Show password">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"></path>
                <circle cx="12" cy="12" r="3"></circle>
              </svg>
            </button>
          </div>
          <div id="userPasswordError" class="field-error hidden"></div>
        </div>
        <div class="field">
          <label id="confirmPasswordLabel">Confirm Password</label>
          <div class="password-wrap">
            <input id="userConfirmPassword" type="password" minlength="6" placeholder="Re-enter password" />
            <button type="button" id="toggleUserConfirmPasswordBtn" class="password-toggle" aria-label="Show confirm password">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"></path>
                <circle cx="12" cy="12" r="3"></circle>
              </svg>
            </button>
          </div>
          <div id="userConfirmPasswordError" class="field-error hidden"></div>
        </div>
        <div class="actions">
          <button type="button" id="cancelModalBtn" class="btn btn-ghost">Cancel</button>
          <button type="submit" class="btn btn-primary">Save User</button>
        </div>
      </form>
    </div>
  </div>

  <!-- Delete Confirmation Modal -->
  <div id="deleteModal" class="modal-backdrop hidden">
    <div class="card modal" style="max-width:400px;">
      <div class="modal-header">
        <h2>Delete User</h2>
        <button type="button" id="closeDeleteBtn" class="btn btn-ghost btn-sm">✕</button>
      </div>
      <p id="deletePrompt" style="margin:0; color:var(--muted); font-size:14px; line-height:1.5;"></p>
      <div class="actions">
        <button type="button" id="cancelDeleteBtn" class="btn btn-ghost">Cancel</button>
        <button type="button" id="confirmDeleteBtn" class="btn btn-danger-solid">Delete</button>
      </div>
    </div>
  </div>

  <div id="toast" class="toast hidden"></div>

  <script>
    const TOKEN_KEY = 'ep_super_admin_token';
    const USER_KEY = 'ep_super_admin_user';
    const THEME_KEY = 'ep_dashboard_theme';

    let token = localStorage.getItem(TOKEN_KEY) || '';
    let currentUser = JSON.parse(localStorage.getItem(USER_KEY) || 'null');
    let usersCache = [];
    let selectedRoleFilter = '';
    let pendingDeleteId = null;
    let toastTimer = null;

    const loginView = document.getElementById('loginView');
    const appView = document.getElementById('appView');
    const loginError = document.getElementById('loginError');
    const tableError = document.getElementById('tableError');
    const modalError = document.getElementById('modalError');
    const userModal = document.getElementById('userModal');
    const deleteModal = document.getElementById('deleteModal');

    function applyTheme(theme) {
      document.documentElement.setAttribute('data-theme', theme);
      localStorage.setItem(THEME_KEY, theme);
      document.querySelectorAll('[data-set-theme]').forEach(btn => {
        btn.classList.toggle('active', btn.dataset.setTheme === theme);
      });
    }

    function initTheme() {
      const saved = localStorage.getItem(THEME_KEY);
      if (saved === 'light' || saved === 'dark') {
        applyTheme(saved);
        return;
      }
      const prefersDark = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches;
      applyTheme(prefersDark ? 'dark' : 'light');
    }

    function showToast(msg) {
      const toast = document.getElementById('toast');
      toast.textContent = msg;
      toast.classList.remove('hidden');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => toast.classList.add('hidden'), 3200);
    }

    function showError(el, msg) {
      el.textContent = msg;
      el.classList.remove('hidden');
    }
    function clearError(el) {
      el.textContent = '';
      el.classList.add('hidden');
    }

    async function api(path, options = {}) {
      const headers = { 'Content-Type': 'application/json', ...(options.headers || {}) };
      if (token) headers['Authorization'] = 'Bearer ' + token;
      const res = await fetch(path, { cache: 'no-store', ...options, headers });
      if (res.status === 204) return null;
      const data = await res.json().catch(() => ({}));
      if (!res.ok) throw new Error(data.message || data.detail || 'Request failed');
      return data;
    }

    function renderSession() {
      if (token && currentUser && currentUser.role === 'super_admin') {
        loginView.classList.add('hidden');
        appView.classList.remove('hidden');
        document.getElementById('adminIdentity').textContent = `Signed in as ${currentUser.email}`;
        loadUsers();
      } else {
        appView.classList.add('hidden');
        loginView.classList.remove('hidden');
      }
    }

    async function loadUsers(showNotice = false) {
      clearError(tableError);
      const search = document.getElementById('searchInput').value.trim();
      const params = new URLSearchParams();
      if (selectedRoleFilter) params.set('role', selectedRoleFilter);
      if (search) params.set('search', search);
      const qs = params.toString() ? '?' + params.toString() : '';
      try {
        usersCache = await api('/v1/admin/users' + qs);
        renderUsers(usersCache);
        if (showNotice) showToast('Users list refreshed.');
      } catch (err) {
        if (err.message.toLowerCase().includes('token') || err.message.toLowerCase().includes('auth')) {
          logout();
          return;
        }
        showError(tableError, err.message);
      }
    }

    function roleLabel(role) {
      if (role === 'super_admin') return 'Super Admin';
      if (role === 'organizer') return 'Organizer';
      return 'Attendee';
    }

    function initials(name) {
      const parts = String(name || 'U').trim().split(' ').filter(Boolean);
      return ((parts[0]?.[0] || '') + (parts[1]?.[0] || '')).toUpperCase() || 'U';
    }

    function escapeHtml(str) {
      return String(str).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
    }

    function renderUsers(users) {
      document.getElementById('statTotal').textContent = users.length;
      document.getElementById('statOrganizers').textContent = users.filter(u => u.role === 'organizer').length;
      document.getElementById('statAttendees').textContent = users.filter(u => u.role === 'attendee').length;
      document.getElementById('statAdmins').textContent = users.filter(u => u.role === 'super_admin').length;

      const tbody = document.getElementById('usersBody');
      const emptyState = document.getElementById('emptyState');
      tbody.innerHTML = '';

      if (users.length === 0) {
        emptyState.classList.remove('hidden');
        return;
      }
      emptyState.classList.add('hidden');

      for (const u of users) {
        const tr = document.createElement('tr');
        const isSelf = currentUser && u.id === currentUser.id;
        const avatarStyle = u.role === 'super_admin'
          ? 'background:var(--warn-soft); color:var(--warn);'
          : u.role === 'organizer'
          ? 'background:var(--primary-soft); color:var(--primary);'
          : 'background:var(--success-soft); color:var(--success);';

        const isSuperAdmin = u.role === 'super_admin';
        const actionsHtml = isSuperAdmin
          ? ''
          : `<button class="btn btn-ghost btn-sm" onclick="openEditModal('${u.id}')">Edit</button>
            ${isSelf ? '' : `<button class="btn btn-danger btn-sm" onclick="openDeleteModal('${u.id}', '${escapeHtml(u.email)}')">Delete</button>`}`;

        const avatarContent = u.photo_url
          ? `<img src="${escapeHtml(u.photo_url)}" alt="${escapeHtml(u.name)}" onerror="this.parentElement.textContent='${escapeHtml(initials(u.name))}'" />`
          : escapeHtml(initials(u.name));

        tr.innerHTML = `
          <td>
            <div class="user-cell">
              <div class="avatar" style="${avatarStyle}">${avatarContent}</div>
              <div>
                <div class="user-name">${escapeHtml(u.name)}</div>
                <div class="user-email">${escapeHtml(u.email)}</div>
              </div>
            </div>
          </td>
          <td>${escapeHtml(u.department || '—')}</td>
          <td><span class="badge badge-${u.role}"><span class="badge-dot"></span>${roleLabel(u.role)}</span></td>
          <td style="text-align:right; white-space:nowrap;">${actionsHtml}</td>
        `;
        tbody.appendChild(tr);
      }
    }

    const ROLE_ICONS = {
      organizer: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect><line x1="16" y1="2" x2="16" y2="6"></line><line x1="8" y1="2" x2="8" y2="6"></line><line x1="3" y1="10" x2="21" y2="10"></line></svg>',
      attendee: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path><circle cx="12" cy="7" r="4"></circle></svg>',
      super_admin: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path></svg>',
    };

    function setRoleDropdown(role) {
      document.getElementById('userRole').value = role;
      document.getElementById('roleTriggerLabel').textContent = roleLabel(role);
      document.getElementById('roleTriggerIcon').innerHTML = ROLE_ICONS[role] || ROLE_ICONS.organizer;
      document.querySelectorAll('#roleMenu .select-option').forEach(opt => {
        const isSel = opt.dataset.roleValue === role;
        opt.classList.toggle('selected', isSel);
        opt.querySelector('.select-check').classList.toggle('hidden', !isSel);
      });
    }

    function closeRoleDropdown() {
      document.getElementById('roleDropdown').classList.remove('open');
      document.getElementById('roleMenu').classList.add('hidden');
      document.getElementById('roleTrigger').setAttribute('aria-expanded', 'false');
    }

    function setFieldError(inputId, errorId, msg) {
      const input = document.getElementById(inputId);
      const errEl = document.getElementById(errorId);
      if (msg) {
        input.classList.add('input-invalid');
        errEl.textContent = msg;
        errEl.classList.remove('hidden');
      } else {
        input.classList.remove('input-invalid');
        errEl.textContent = '';
        errEl.classList.add('hidden');
      }
    }

    function clearAllFieldErrors() {
      [
        ['loginEmail', 'loginEmailError'],
        ['loginPassword', 'loginPasswordError'],
        ['userName', 'userNameError'],
        ['userEmail', 'userEmailError'],
        ['userPassword', 'userPasswordError'],
        ['userConfirmPassword', 'userConfirmPasswordError'],
      ].forEach(([i, e]) => setFieldError(i, e, ''));
    }

    function isValidEmail(email) {
      return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
    }

    function openCreateModal() {
      clearError(modalError);
      clearAllFieldErrors();
      closeRoleDropdown();
      document.getElementById('modalTitle').textContent = 'Create User';
      document.getElementById('editUserId').value = '';
      document.getElementById('userName').value = '';
      document.getElementById('userEmail').value = '';
      document.getElementById('userEmail').disabled = false;
      setRoleDropdown('organizer');
      document.getElementById('userDept').value = '';
      document.getElementById('userPassword').value = '';
      document.getElementById('userPassword').type = 'password';
      document.getElementById('userPassword').required = true;
      document.getElementById('passwordLabel').textContent = 'Password';
      document.getElementById('userConfirmPassword').value = '';
      document.getElementById('userConfirmPassword').type = 'password';
      document.getElementById('userConfirmPassword').required = true;
      document.getElementById('confirmPasswordLabel').textContent = 'Confirm Password';
      userModal.classList.remove('hidden');
    }

    window.openEditModal = function(id) {
      const u = usersCache.find(item => item.id === id);
      if (!u) return;
      clearError(modalError);
      clearAllFieldErrors();
      closeRoleDropdown();
      document.getElementById('modalTitle').textContent = 'Edit User';
      document.getElementById('editUserId').value = u.id;
      document.getElementById('userName').value = u.name;
      document.getElementById('userEmail').value = u.email;
      document.getElementById('userEmail').disabled = true;
      setRoleDropdown(u.role);
      document.getElementById('userDept').value = u.department || '';
      document.getElementById('userPassword').value = '';
      document.getElementById('userPassword').type = 'password';
      document.getElementById('userPassword').required = false;
      document.getElementById('passwordLabel').textContent = 'New Password (optional)';
      document.getElementById('userConfirmPassword').value = '';
      document.getElementById('userConfirmPassword').type = 'password';
      document.getElementById('userConfirmPassword').required = false;
      document.getElementById('confirmPasswordLabel').textContent = 'Confirm New Password (optional)';
      userModal.classList.remove('hidden');
    };

    window.openDeleteModal = function(id, email) {
      pendingDeleteId = id;
      document.getElementById('deletePrompt').textContent = `Are you sure you want to permanently delete ${email}? This action cannot be undone.`;
      deleteModal.classList.remove('hidden');
    };

    function closeDeleteModal() {
      pendingDeleteId = null;
      deleteModal.classList.add('hidden');
    }

    function logout() {
      token = '';
      currentUser = null;
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
      renderSession();
    }

    document.getElementById('loginForm').addEventListener('submit', async (e) => {
      e.preventDefault();
      clearError(loginError);
      clearAllFieldErrors();
      const email = document.getElementById('loginEmail').value.trim();
      const password = document.getElementById('loginPassword').value;
      let valid = true;
      if (!isValidEmail(email)) {
        setFieldError('loginEmail', 'loginEmailError', 'Enter a valid email address.');
        valid = false;
      }
      if (!password) {
        setFieldError('loginPassword', 'loginPasswordError', 'Password is required.');
        valid = false;
      }
      if (!valid) return;

      try {
        const res = await api('/v1/auth/login', {
          method: 'POST',
          body: JSON.stringify({ email, password }),
        });
        if (res.user.role !== 'super_admin') {
          showError(loginError, 'Super Admin role is required to access the dashboard.');
          return;
        }
        token = res.access_token;
        currentUser = res.user;
        localStorage.setItem(TOKEN_KEY, token);
        localStorage.setItem(USER_KEY, JSON.stringify(currentUser));
        renderSession();
      } catch (err) {
        showError(loginError, err.message);
      }
    });

    document.getElementById('userForm').addEventListener('submit', async (e) => {
      e.preventDefault();
      clearError(modalError);
      clearAllFieldErrors();
      const id = document.getElementById('editUserId').value;
      const name = document.getElementById('userName').value.trim();
      const email = document.getElementById('userEmail').value.trim();
      const role = document.getElementById('userRole').value;
      const department = document.getElementById('userDept').value.trim() || null;
      const password = document.getElementById('userPassword').value;
      const confirmPassword = document.getElementById('userConfirmPassword').value;

      let valid = true;
      if (name.length < 2) {
        setFieldError('userName', 'userNameError', 'Name must be at least 2 characters.');
        valid = false;
      }
      if (!id && !isValidEmail(email)) {
        setFieldError('userEmail', 'userEmailError', 'Enter a valid email address.');
        valid = false;
      }
      if (!id || password || confirmPassword) {
        if (password.length < 6) {
          setFieldError('userPassword', 'userPasswordError', 'Password must be at least 6 characters.');
          valid = false;
        }
        if (password !== confirmPassword) {
          setFieldError('userConfirmPassword', 'userConfirmPasswordError', 'Passwords do not match.');
          valid = false;
        }
      }
      if (!valid) return;

      try {
        if (id) {
          const payload = { name, role, department };
          if (password) payload.password = password;
          await api('/v1/admin/users/' + id, { method: 'PATCH', body: JSON.stringify(payload) });
          showToast('User updated successfully.');
        } else {
          await api('/v1/admin/users', {
            method: 'POST',
            body: JSON.stringify({
              name,
              email: document.getElementById('userEmail').value.trim(),
              password,
              role,
              department,
            }),
          });
          showToast('User created successfully.');
        }
        userModal.classList.add('hidden');
        loadUsers();
      } catch (err) {
        showError(modalError, err.message);
      }
    });

    document.getElementById('confirmDeleteBtn').addEventListener('click', async () => {
      if (!pendingDeleteId) return;
      try {
        await api('/v1/admin/users/' + pendingDeleteId, { method: 'DELETE' });
        closeDeleteModal();
        showToast('User deleted.');
        loadUsers();
      } catch (err) {
        closeDeleteModal();
        showError(tableError, err.message);
      }
    });

    document.getElementById('rolePills').addEventListener('click', (e) => {
      const btn = e.target.closest('.pill');
      if (!btn) return;
      selectedRoleFilter = btn.dataset.role || '';
      document.querySelectorAll('#rolePills .pill').forEach(p => p.classList.remove('active'));
      btn.classList.add('active');
      loadUsers();
    });

    document.querySelectorAll('[data-set-theme]').forEach(btn => {
      btn.addEventListener('click', () => applyTheme(btn.dataset.setTheme));
    });
    document.getElementById('togglePasswordBtn').addEventListener('click', () => {
      const pw = document.getElementById('loginPassword');
      pw.type = pw.type === 'password' ? 'text' : 'password';
    });
    document.getElementById('toggleUserPasswordBtn').addEventListener('click', () => {
      const pw = document.getElementById('userPassword');
      pw.type = pw.type === 'password' ? 'text' : 'password';
    });
    document.getElementById('toggleUserConfirmPasswordBtn').addEventListener('click', () => {
      const pw = document.getElementById('userConfirmPassword');
      pw.type = pw.type === 'password' ? 'text' : 'password';
    });
    document.getElementById('refreshBtn').addEventListener('click', async () => {
      const btn = document.getElementById('refreshBtn');
      btn.classList.remove('spinning');
      void btn.offsetWidth;
      btn.classList.add('spinning');
      btn.disabled = true;
      await loadUsers(true);
      btn.disabled = false;
    });
    document.getElementById('roleTrigger').addEventListener('click', (e) => {
      e.stopPropagation();
      const dd = document.getElementById('roleDropdown');
      const menu = document.getElementById('roleMenu');
      const isOpen = dd.classList.toggle('open');
      menu.classList.toggle('hidden', !isOpen);
      document.getElementById('roleTrigger').setAttribute('aria-expanded', String(isOpen));
    });
    document.getElementById('roleMenu').addEventListener('click', (e) => {
      const opt = e.target.closest('.select-option');
      if (!opt) return;
      setRoleDropdown(opt.dataset.roleValue);
      closeRoleDropdown();
    });
    document.addEventListener('click', (e) => {
      if (!document.getElementById('roleDropdown').contains(e.target)) {
        closeRoleDropdown();
      }
    });
    document.getElementById('createUserBtn').addEventListener('click', openCreateModal);
    document.getElementById('cancelModalBtn').addEventListener('click', () => userModal.classList.add('hidden'));
    document.getElementById('closeModalIconBtn').addEventListener('click', () => userModal.classList.add('hidden'));
    document.getElementById('cancelDeleteBtn').addEventListener('click', closeDeleteModal);
    document.getElementById('closeDeleteBtn').addEventListener('click', closeDeleteModal);
    document.getElementById('logoutBtn').addEventListener('click', logout);
    [
      ['loginEmail', 'loginEmailError'],
      ['loginPassword', 'loginPasswordError'],
      ['userName', 'userNameError'],
      ['userEmail', 'userEmailError'],
      ['userPassword', 'userPasswordError'],
      ['userConfirmPassword', 'userConfirmPasswordError'],
    ].forEach(([i, e]) => {
      document.getElementById(i).addEventListener('input', () => setFieldError(i, e, ''));
    });

    document.getElementById('searchInput').addEventListener('input', loadUsers);

    initTheme();
    renderSession();
  </script>
</body>
</html>
"""


@router.get('/dashboard', response_class=HTMLResponse)
def admin_dashboard() -> HTMLResponse:
    """Super Admin web dashboard for managing users and Organizer accounts."""
    return HTMLResponse(content=_DASHBOARD_HTML)
