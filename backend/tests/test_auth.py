from collections.abc import Generator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import StaticPool, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database import Base, get_db
from app.main import app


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


def test_health(client: TestClient) -> None:
    response = client.get('/health')
    assert response.status_code == 200
    assert response.json()['status'] == 'ok'


def test_register_login_me_update_refresh_logout_flow(client: TestClient) -> None:
    # Public registration is restricted to Attendee accounts.
    rejected_org = client.post(
        '/v1/auth/register',
        json={
            'name': 'Zara Ahmed',
            'email': 'zara@campus.edu',
            'password': 'password123',
            'role': 'organizer',
            'department': 'Computer Science',
        },
    )
    assert rejected_org.status_code == 422

    rejected_admin = client.post(
        '/v1/auth/register',
        json={
            'name': 'Zara Ahmed',
            'email': 'zara@campus.edu',
            'password': 'password123',
            'role': 'super_admin',
        },
    )
    assert rejected_admin.status_code == 422

    reg = client.post(
        '/v1/auth/register',
        json={
            'name': 'Zara Ahmed',
            'email': 'Zara@Campus.edu',
            'password': 'password123',
            'role': 'attendee',
            'department': 'Computer Science',
        },
    )
    assert reg.status_code == 201
    reg_body = reg.json()
    assert reg_body['token_type'] == 'bearer'
    assert reg_body['user']['email'] == 'zara@campus.edu'
    assert reg_body['user']['role'] == 'attendee'
    assert reg_body['user']['department'] == 'Computer Science'
    assert reg_body['access_token']
    assert reg_body['refresh_token']

    duplicate = client.post(
        '/v1/auth/register',
        json={
            'name': 'Duplicate',
            'email': 'zara@campus.edu',
            'password': 'password123',
            'role': 'attendee',
        },
    )
    assert duplicate.status_code == 409
    assert 'message' in duplicate.json()

    login = client.post(
        '/v1/auth/login',
        json={'email': 'zara@campus.edu', 'password': 'password123'},
    )
    assert login.status_code == 200
    tokens = login.json()
    auth_header = {'Authorization': f"Bearer {tokens['access_token']}"}

    me = client.get('/v1/auth/me', headers=auth_header)
    assert me.status_code == 200
    assert me.json()['name'] == 'Zara Ahmed'

    updated = client.patch(
        '/v1/auth/me',
        headers=auth_header,
        json={'name': 'Zara A.', 'department': 'Software Engineering'},
    )
    assert updated.status_code == 200
    assert updated.json()['name'] == 'Zara A.'
    assert updated.json()['department'] == 'Software Engineering'

    # Refresh rotates the refresh token so the old one cannot be reused.
    refreshed = client.post(
        '/v1/auth/refresh',
        json={'refresh_token': tokens['refresh_token']},
    )
    assert refreshed.status_code == 200
    new_tokens = refreshed.json()
    assert new_tokens['access_token']
    assert new_tokens['refresh_token'] != tokens['refresh_token']

    reused = client.post(
        '/v1/auth/refresh',
        json={'refresh_token': tokens['refresh_token']},
    )
    assert reused.status_code == 401

    logout = client.post(
        '/v1/auth/logout',
        json={'refresh_token': new_tokens['refresh_token']},
    )
    assert logout.status_code == 204

    after_logout = client.post(
        '/v1/auth/refresh',
        json={'refresh_token': new_tokens['refresh_token']},
    )
    assert after_logout.status_code == 401


def test_invalid_login_and_missing_bearer_return_401(client: TestClient) -> None:
    login = client.post(
        '/v1/auth/login',
        json={'email': 'nobody@campus.edu', 'password': 'wrongpassword'},
    )
    assert login.status_code == 401
    assert login.json()['message'] == 'Invalid email or password.'

    me = client.get('/v1/auth/me')
    assert me.status_code == 401
    assert 'message' in me.json()
