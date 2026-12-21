from collections.abc import Generator
from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import StaticPool, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database import Base, get_db
from app.main import app
from app.models import User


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


def _register(client: TestClient, email: str, role: str) -> dict[str, str]:
    res = client.post(
        '/v1/auth/register',
        json={
            'name': email.split('@')[0],
            'email': email,
            'password': 'password123',
        },
    )
    assert res.status_code == 201
    if role != 'attendee':
        db = next(app.dependency_overrides[get_db]())
        try:
            user = db.query(User).filter(User.email == email.lower()).one()
            user.role = role
            db.commit()
        finally:
            db.close()
        login = client.post(
            '/v1/auth/login',
            json={'email': email, 'password': 'password123'},
        )
        assert login.status_code == 200
        return {'Authorization': f"Bearer {login.json()['access_token']}"}
    return {'Authorization': f"Bearer {res.json()['access_token']}"}


def test_outbox_idempotent_replays_for_book_checkin_and_cancel(
    client: TestClient,
) -> None:
    org = _register(client, 'org@campus.edu', 'organizer')
    att = _register(client, 'att@campus.edu', 'attendee')

    start = (datetime.now(timezone.utc) + timedelta(days=1)).isoformat()
    event_id = client.post(
        '/v1/events',
        headers=org,
        json={
            'title': 'Offline Sync Lab',
            'description': 'Verifying X-Op-Id replay idempotency.',
            'category': 'tech',
            'venue': 'Room 301',
            'start_time': start,
            'capacity': 10,
        },
    ).json()['id']

    # Replaying book_ticket with the same X-Op-Id returns the cached 201.
    b1 = client.post(
        '/v1/tickets',
        headers={**att, 'X-Op-Id': 'op-book-1'},
        json={'event_id': event_id},
    )
    b2 = client.post(
        '/v1/tickets',
        headers={**att, 'X-Op-Id': 'op-book-1'},
        json={'event_id': event_id},
    )
    assert b1.status_code == 201
    assert b2.status_code == 201
    assert b2.headers.get('X-Idempotent-Replay') == 'true'
    assert b1.json()['id'] == b2.json()['id']

    ticket = b1.json()

    # Replaying check_in with the same X-Op-Id returns 200 instead of 409!
    c1 = client.post(
        '/v1/tickets/check-in',
        headers={**org, 'X-Op-Id': 'op-scan-1'},
        json={'qr_code': ticket['qr_code'], 'event_id': event_id},
    )
    c2 = client.post(
        '/v1/tickets/check-in',
        headers={**org, 'X-Op-Id': 'op-scan-1'},
        json={'qr_code': ticket['qr_code'], 'event_id': event_id},
    )
    assert c1.status_code == 200
    assert c2.status_code == 200
    assert c2.headers.get('X-Idempotent-Replay') == 'true'
    assert c2.json()['result'] == 'checked_in'

    # Different X-Op-Id still blocks duplicate scan with 409.
    dup = client.post(
        '/v1/tickets/check-in',
        headers={**org, 'X-Op-Id': 'op-scan-different'},
        json={'qr_code': ticket['qr_code'], 'event_id': event_id},
    )
    assert dup.status_code == 409
    assert dup.json()['result'] == 'already_checked_in'

    # Cancel replay test on a second event.
    event2_id = client.post(
        '/v1/events',
        headers=org,
        json={
            'title': 'Cancel Replay Lab',
            'description': 'Verifying cancel X-Op-Id replay.',
            'category': 'seminars',
            'venue': 'Room 302',
            'start_time': start,
            'capacity': 5,
        },
    ).json()['id']
    t2 = client.post(
        '/v1/tickets',
        headers=att,
        json={'event_id': event2_id},
    ).json()
    x1 = client.post(
        f"/v1/tickets/{t2['id']}/cancel",
        headers={**att, 'X-Op-Id': 'op-cancel-1'},
    )
    x2 = client.post(
        f"/v1/tickets/{t2['id']}/cancel",
        headers={**att, 'X-Op-Id': 'op-cancel-1'},
    )
    assert x1.status_code == 200
    assert x2.status_code == 200
    assert x2.headers.get('X-Idempotent-Replay') == 'true'
    assert x2.json()['status'] == 'cancelled'
