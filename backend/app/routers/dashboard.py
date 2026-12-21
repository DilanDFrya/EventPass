from fastapi import APIRouter
from fastapi.responses import HTMLResponse

router = APIRouter(tags=['Dashboard'])

_DASHBOARD_HTML = """<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>EventPass • Super Admin User Management</title>
  <style>
    :root {
      --bg: #0b1020;
      --surface: #131a2e;
      --surface-2: #1a2340;
      --border: rgba(255,255,255,0.09);
      --text: #f8fafc;
      --muted: #94a3b8;
      --primary: #6366f1;
      --primary-2: #7c3aed;
      --success: #10b981;
      --warn: #f59e0b;
      --danger: #ef4444;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: radial-gradient(circle at top right, #1e1b4b 0%, var(--bg) 55%);
      color: var(--text);
      min-height: 100vh;
    }
    .container { max-width: 1120px; margin: 0 auto; padding: 28px 20px 60px; }
    .topbar {
      display: flex; align-items: center; justify-content: space-between;
      gap: 16px; margin-bottom: 24px; flex-wrap: wrap;
    }
    .brand { display: flex; align-items: center; gap: 12px; }
    .logo {
      width: 42px; height: 42px; border-radius: 12px;
      background: linear-gradient(135deg, var(--primary), var(--primary-2));
      display: grid; place-items: center; font-weight: 800; font-size: 18px;
    }
    h1 { margin: 0; font-size: 20px; font-weight: 800; }
    .subtitle { margin: 2px 0 0; color: var(--muted); font-size: 13px; }
    .card {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 18px; padding: 20px; box-shadow: 0 14px 36px rgba(0,0,0,0.28);
    }
    .login-wrap { max-width: 420px; margin: 72px auto; }
    .field { margin-bottom: 14px; }
    label { display: block; font-size: 12px; color: var(--muted); margin-bottom: 6px; font-weight: 600; }
    input, select {
      width: 100%; padding: 10px 12px; border-radius: 10px;
      border: 1px solid var(--border); background: var(--surface-2); color: var(--text);
      font-size: 14px; outline: none;
    }
    input:focus, select:focus { border-color: var(--primary); }
    .btn {
      border: 0; border-radius: 10px; padding: 10px 16px; font-weight: 700;
      font-size: 14px; cursor: pointer; display: inline-flex; align-items: center; gap: 8px;
    }
    .btn-primary { background: linear-gradient(135deg, var(--primary), var(--primary-2)); color: #fff; }
    .btn-ghost { background: var(--surface-2); color: var(--text); border: 1px solid var(--border); }
    .btn-danger { background: rgba(239,68,68,0.16); color: #fca5a5; border: 1px solid rgba(239,68,68,0.3); }
    .btn-sm { padding: 6px 10px; font-size: 12px; border-radius: 8px; }
    .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 14px; margin-bottom: 20px; }
    .stat-label { font-size: 12px; color: var(--muted); }
    .stat-val { font-size: 26px; font-weight: 800; margin-top: 4px; }
    .toolbar { display: flex; gap: 12px; flex-wrap: wrap; align-items: center; margin-bottom: 16px; }
    .toolbar input { flex: 1; min-width: 220px; }
    .toolbar select { width: auto; min-width: 160px; }
    table { width: 100%; border-collapse: collapse; }
    th, td { text-align: left; padding: 12px 10px; border-bottom: 1px solid var(--border); font-size: 14px; }
    th { color: var(--muted); font-size: 12px; text-transform: uppercase; letter-spacing: 0.04em; }
    .badge {
      display: inline-block; padding: 4px 10px; border-radius: 999px; font-size: 12px; font-weight: 700;
    }
    .badge-super_admin { background: rgba(245,158,11,0.18); color: #fcd34d; }
    .badge-organizer { background: rgba(99,102,241,0.2); color: #a5b4fc; }
    .badge-attendee { background: rgba(16,185,129,0.18); color: #6ee7b7; }
    .error { color: #fca5a5; font-size: 13px; margin-bottom: 12px; }
    .hidden { display: none !important; }
    .modal-backdrop {
      position: fixed; inset: 0; background: rgba(0,0,0,0.65);
      display: grid; place-items: center; padding: 16px; z-index: 50;
    }
    .modal { width: 100%; max-width: 440px; }
    .actions { display: flex; gap: 8px; justify-content: flex-end; margin-top: 16px; }
  </style>
</head>
<body>
  <div class="container">
    <div id="loginView" class="login-wrap card">
      <div class="brand" style="margin-bottom: 18px;">
        <div class="logo">EP</div>
        <div>
          <h1>EventPass Admin</h1>
          <p class="subtitle">Super Admin User Management Dashboard</p>
        </div>
      </div>
      <div id="loginError" class="error hidden"></div>
      <form id="loginForm">
        <div class="field">
          <label>Super Admin Email</label>
          <input id="loginEmail" type="email" required placeholder="admin@eventpass.dev" />
        </div>
        <div class="field">
          <label>Password</label>
          <input id="loginPassword" type="password" required placeholder="••••••••" />
        </div>
        <button type="submit" class="btn btn-primary" style="width:100%; justify-content:center;">Sign In</button>
      </form>
    </div>

    <div id="appView" class="hidden">
      <div class="topbar">
        <div class="brand">
          <div class="logo">EP</div>
          <div>
            <h1>User Management Dashboard</h1>
            <p class="subtitle" id="adminIdentity">Super Admin</p>
          </div>
        </div>
        <div style="display:flex; gap:10px;">
          <button id="createUserBtn" class="btn btn-primary">+ Create Organizer / User</button>
          <button id="logoutBtn" class="btn btn-ghost">Sign Out</button>
        </div>
      </div>

      <div class="stats">
        <div class="card"><div class="stat-label">Total Users</div><div class="stat-val" id="statTotal">0</div></div>
        <div class="card"><div class="stat-label">Organizers</div><div class="stat-val" id="statOrganizers">0</div></div>
        <div class="card"><div class="stat-label">Attendees</div><div class="stat-val" id="statAttendees">0</div></div>
        <div class="card"><div class="stat-label">Super Admins</div><div class="stat-val" id="statAdmins">0</div></div>
      </div>

      <div class="card">
        <div class="toolbar">
          <input id="searchInput" type="search" placeholder="Search by name, email, or department..." />
          <select id="roleFilter">
            <option value="">All Roles</option>
            <option value="organizer">Organizers</option>
            <option value="attendee">Attendees</option>
            <option value="super_admin">Super Admins</option>
          </select>
        </div>
        <div id="tableError" class="error hidden"></div>
        <div style="overflow-x:auto;">
          <table>
            <thead>
              <tr>
                <th>Name</th>
                <th>Email</th>
                <th>Department</th>
                <th>Role</th>
                <th style="text-align:right;">Actions</th>
              </tr>
            </thead>
            <tbody id="usersBody"></tbody>
          </table>
        </div>
      </div>
    </div>
  </div>

  <div id="userModal" class="modal-backdrop hidden">
    <div class="card modal">
      <h2 id="modalTitle" style="margin:0 0 14px; font-size:18px;">Create User</h2>
      <div id="modalError" class="error hidden"></div>
      <form id="userForm">
        <input id="editUserId" type="hidden" />
        <div class="field">
          <label>Full Name</label>
          <input id="userName" type="text" required minlength="2" />
        </div>
        <div class="field" id="emailFieldWrap">
          <label>Email</label>
          <input id="userEmail" type="email" required />
        </div>
        <div class="field">
          <label>Role</label>
          <select id="userRole">
            <option value="organizer">Organizer</option>
            <option value="attendee">Attendee</option>
            <option value="super_admin">Super Admin</option>
          </select>
        </div>
        <div class="field">
          <label>Department (optional)</label>
          <input id="userDept" type="text" />
        </div>
        <div class="field">
          <label id="passwordLabel">Password</label>
          <input id="userPassword" type="password" minlength="6" />
        </div>
        <div class="actions">
          <button type="button" id="cancelModalBtn" class="btn btn-ghost">Cancel</button>
          <button type="submit" class="btn btn-primary">Save</button>
        </div>
      </form>
    </div>
  </div>

  <script>
    const TOKEN_KEY = 'ep_super_admin_token';
    const USER_KEY = 'ep_super_admin_user';
    let token = localStorage.getItem(TOKEN_KEY) || '';
    let currentUser = JSON.parse(localStorage.getItem(USER_KEY) || 'null');
    let usersCache = [];

    const loginView = document.getElementById('loginView');
    const appView = document.getElementById('appView');
    const loginError = document.getElementById('loginError');
    const tableError = document.getElementById('tableError');
    const modalError = document.getElementById('modalError');
    const userModal = document.getElementById('userModal');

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
      const res = await fetch(path, { ...options, headers });
      if (res.status === 204) return null;
      const data = await res.json().catch(() => ({}));
      if (!res.ok) throw new Error(data.message || data.detail || 'Request failed');
      return data;
    }

    function renderSession() {
      if (token && currentUser && currentUser.role === 'super_admin') {
        loginView.classList.add('hidden');
        appView.classList.remove('hidden');
        document.getElementById('adminIdentity').textContent = `${currentUser.name} (${currentUser.email})`;
        loadUsers();
      } else {
        appView.classList.add('hidden');
        loginView.classList.remove('hidden');
      }
    }

    async function loadUsers() {
      clearError(tableError);
      const role = document.getElementById('roleFilter').value;
      const search = document.getElementById('searchInput').value.trim();
      const params = new URLSearchParams();
      if (role) params.set('role', role);
      if (search) params.set('search', search);
      const qs = params.toString() ? '?' + params.toString() : '';
      try {
        usersCache = await api('/v1/admin/users' + qs);
        renderUsers(usersCache);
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

    function renderUsers(users) {
      document.getElementById('statTotal').textContent = users.length;
      document.getElementById('statOrganizers').textContent = users.filter(u => u.role === 'organizer').length;
      document.getElementById('statAttendees').textContent = users.filter(u => u.role === 'attendee').length;
      document.getElementById('statAdmins').textContent = users.filter(u => u.role === 'super_admin').length;

      const tbody = document.getElementById('usersBody');
      tbody.innerHTML = '';
      for (const u of users) {
        const tr = document.createElement('tr');
        const isSelf = currentUser && u.id === currentUser.id;
        tr.innerHTML = `
          <td><strong>${escapeHtml(u.name)}</strong></td>
          <td>${escapeHtml(u.email)}</td>
          <td>${escapeHtml(u.department || '—')}</td>
          <td><span class="badge badge-${u.role}">${roleLabel(u.role)}</span></td>
          <td style="text-align:right; white-space:nowrap;">
            <button class="btn btn-ghost btn-sm" onclick="openEditModal('${u.id}')">Edit</button>
            ${isSelf ? '' : `<button class="btn btn-danger btn-sm" onclick="deleteUser('${u.id}', '${escapeHtml(u.email)}')">Delete</button>`}
          </td>
        `;
        tbody.appendChild(tr);
      }
    }

    function escapeHtml(str) {
      return String(str).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
    }

    function openCreateModal() {
      clearError(modalError);
      document.getElementById('modalTitle').textContent = 'Create User';
      document.getElementById('editUserId').value = '';
      document.getElementById('userName').value = '';
      document.getElementById('userEmail').value = '';
      document.getElementById('userEmail').disabled = false;
      document.getElementById('emailFieldWrap').classList.remove('hidden');
      document.getElementById('userRole').value = 'organizer';
      document.getElementById('userDept').value = '';
      document.getElementById('userPassword').value = '';
      document.getElementById('userPassword').required = true;
      document.getElementById('passwordLabel').textContent = 'Password';
      userModal.classList.remove('hidden');
    }

    window.openEditModal = function(id) {
      const u = usersCache.find(item => item.id === id);
      if (!u) return;
      clearError(modalError);
      document.getElementById('modalTitle').textContent = 'Edit User';
      document.getElementById('editUserId').value = u.id;
      document.getElementById('userName').value = u.name;
      document.getElementById('userEmail').value = u.email;
      document.getElementById('userEmail').disabled = true;
      document.getElementById('emailFieldWrap').classList.remove('hidden');
      document.getElementById('userRole').value = u.role;
      document.getElementById('userDept').value = u.department || '';
      document.getElementById('userPassword').value = '';
      document.getElementById('userPassword').required = false;
      document.getElementById('passwordLabel').textContent = 'New Password (optional)';
      userModal.classList.remove('hidden');
    };

    window.deleteUser = async function(id, email) {
      if (!confirm(`Delete user ${email}?`)) return;
      try {
        await api('/v1/admin/users/' + id, { method: 'DELETE' });
        loadUsers();
      } catch (err) {
        showError(tableError, err.message);
      }
    };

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
      try {
        const res = await api('/v1/auth/login', {
          method: 'POST',
          body: JSON.stringify({
            email: document.getElementById('loginEmail').value,
            password: document.getElementById('loginPassword').value,
          }),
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
      const id = document.getElementById('editUserId').value;
      const name = document.getElementById('userName').value.trim();
      const role = document.getElementById('userRole').value;
      const department = document.getElementById('userDept').value.trim() || null;
      const password = document.getElementById('userPassword').value;

      try {
        if (id) {
          const payload = { name, role, department };
          if (password) payload.password = password;
          await api('/v1/admin/users/' + id, { method: 'PATCH', body: JSON.stringify(payload) });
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
        }
        userModal.classList.add('hidden');
        loadUsers();
      } catch (err) {
        showError(modalError, err.message);
      }
    });

    document.getElementById('createUserBtn').addEventListener('click', openCreateModal);
    document.getElementById('cancelModalBtn').addEventListener('click', () => userModal.classList.add('hidden'));
    document.getElementById('logoutBtn').addEventListener('click', logout);
    document.getElementById('roleFilter').addEventListener('change', loadUsers);
    document.getElementById('searchInput').addEventListener('input', loadUsers);

    renderSession();
  </script>
</body>
</html>
"""


@router.get('/dashboard', response_class=HTMLResponse)
def admin_dashboard() -> HTMLResponse:
    """Super Admin web dashboard for managing users and Organizer accounts."""
    return HTMLResponse(content=_DASHBOARD_HTML)
