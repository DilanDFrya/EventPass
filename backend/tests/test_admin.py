from collections.abc import Generator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import StaticPool, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database import Base, get_db
from app.main import app
from app.models import User
from app.security import hash_password


@pytest.fixture()
def client() -> Generator[TestClient, None, None]:
    test_engine = create_engine(
        'sqlite://',
        connect_args={'check_same_thread': False},
        poolclass=StaticPool,
    )
    TestingSessionLocal = sessionmaker(
        bind=test_engine,
        autoflush=False,
        autocommit=False,
    )
    Base.metadata.create_all(bind=test_engine)

    def _override_get_db() -> Generator[Session, None, None]:
        db = TestingSessionLocal()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = _override_get_db
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=test_engine)


def _create_super_admin_headers(client: TestClient) -> dict[str, str]:
    db = next(app.dependency_overrides[get_db]())
    try:
        db.add(
            User(
                name='Super Admin',
                email='admin@eventpass.dev',
                password_hash=hash_password('SuperAdmin123!'),
                role='super_admin',
                department='Administration',
            )
        )
        db.commit()
    finally:
        db.close()

    login = client.post(
        '/v1/auth/login',
        json={'email': 'admin@eventpass.dev', 'password': 'SuperAdmin123!'},
    )
    assert login.status_code == 200
    return {'Authorization': f"Bearer {login.json()['access_token']}"}


def test_super_admin_user_management_and_dashboard(client: TestClient) -> None:
    admin_headers = _create_super_admin_headers(client)

    # Attendee cannot access /v1/admin/users.
    att_reg = client.post(
        '/v1/auth/register',
        json={
            'name': 'Alan Attendee',
            'email': 'alan@campus.edu',
            'password': 'password123',
        },
    )
    assert att_reg.status_code == 201
    att_headers = {'Authorization': f"Bearer {att_reg.json()['access_token']}"}
    assert client.get('/v1/admin/users', headers=att_headers).status_code == 403

    # Super Admin creates an Organizer account.
    created = client.post(
        '/v1/admin/users',
        headers=admin_headers,
        json={
            'name': 'Sara Organizer',
            'email': 'sara@campus.edu',
            'password': 'password123',
            'role': 'organizer',
            'department': 'CS',
        },
    )
    assert created.status_code == 201
    org_id = created.json()['id']
    assert created.json()['role'] == 'organizer'

    # Organizer can log in, but cannot access /v1/admin/users.
    org_login = client.post(
        '/v1/auth/login',
        json={'email': 'sara@campus.edu', 'password': 'password123'},
    )
    assert org_login.status_code == 200
    org_headers = {'Authorization': f"Bearer {org_login.json()['access_token']}"}
    assert client.get('/v1/admin/users', headers=org_headers).status_code == 403

    # Super Admin lists & filters users.
    all_users = client.get('/v1/admin/users', headers=admin_headers)
    assert all_users.status_code == 200
    assert len(all_users.json()) == 3

    only_orgs = client.get('/v1/admin/users?role=organizer', headers=admin_headers)
    assert only_orgs.status_code == 200
    assert len(only_orgs.json()) == 1

    # Super Admin updates user role.
    updated = client.patch(
        f'/v1/admin/users/{org_id}',
        headers=admin_headers,
        json={'role': 'attendee', 'department': 'IT'},
    )
    assert updated.status_code == 200
    assert updated.json()['role'] == 'attendee'
    assert updated.json()['department'] == 'IT'

    # Super Admin deletes user.
    deleted = client.delete(f'/v1/admin/users/{org_id}', headers=admin_headers)
    assert deleted.status_code == 204

    # Super Admin is blocked from logging into the mobile app.
    mobile_login = client.post(
        '/v1/auth/login',
        json={
            'email': 'admin@eventpass.dev',
            'password': 'SuperAdmin123!',
            'client': 'mobile',
        },
    )
    assert mobile_login.status_code == 403

    # Web dashboard serves HTML.
    dash = client.get('/dashboard')
    assert dash.status_code == 200
    assert 'User Management Dashboard' in dash.text
