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


def _auth(client: TestClient, *, email: str, role: str, name: str) -> dict[str, str]:
    res = client.post(
        '/v1/auth/register',
        json={
            'name': name,
            'email': email,
            'password': 'password123',
            'department': 'CS',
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


def test_booking_cancellation_qr_checkin_and_duplicate_prevention(
    client: TestClient,
) -> None:
    org_headers = _auth(client, email='org@campus.edu', role='organizer', name='Sara Org')
    other_org_headers = _auth(client, email='org2@campus.edu', role='organizer', name='Other Org')
    att1_headers = _auth(client, email='a1@campus.edu', role='attendee', name='Alan One')
    att2_headers = _auth(client, email='a2@campus.edu', role='attendee', name='Maya Two')

    start = (datetime.now(timezone.utc) + timedelta(days=1)).isoformat()
    event_res = client.post(
        '/v1/events',
        headers=org_headers,
        json={
            'title': 'QR Demo Lab',
            'description': 'Testing one-tap booking and QR door scanning.',
            'category': 'tech',
            'venue': 'Hall 1',
            'start_time': start,
            'capacity': 1,
        },
    )
    assert event_res.status_code == 201
    event_id = event_res.json()['id']

    # First attendee books the sole seat.
    t1_res = client.post('/v1/tickets', headers=att1_headers, json={'event_id': event_id})
    assert t1_res.status_code == 201
    t1 = t1_res.json()
    assert t1['status'] == 'booked'
    assert t1['qr_code'].startswith('EP:')

    # Duplicate booking by same attendee blocked.
    dup = client.post('/v1/tickets', headers=att1_headers, json={'event_id': event_id})
    assert dup.status_code == 409

    # Sold-out booking by second attendee blocked.
    sold_out = client.post('/v1/tickets', headers=att2_headers, json={'event_id': event_id})
    assert sold_out.status_code == 409

    # Event remaining seats updated immediately.
    ev = client.get(f'/v1/events/{event_id}').json()
    assert ev['booked_count'] == 1
    assert ev['remaining_seats'] == 0
    assert ev['checked_in_count'] == 0

    # Cancel frees up the seat and scanning cancelled QR fails.
    cancelled = client.post(f"/v1/tickets/{t1['id']}/cancel", headers=att1_headers)
    assert cancelled.status_code == 200
    assert cancelled.json()['status'] == 'cancelled'

    scan_cancelled = client.post(
        '/v1/tickets/check-in',
        headers=org_headers,
        json={'qr_code': t1['qr_code'], 'event_id': event_id},
    )
    assert scan_cancelled.status_code == 409
    assert scan_cancelled.json()['result'] == 'cancelled'

    # Second attendee can now book the freed seat.
    t2_res = client.post('/v1/tickets', headers=att2_headers, json={'event_id': event_id})
    assert t2_res.status_code == 201
    t2 = t2_res.json()

    # Other organizer cannot check in tickets for this event.
    forbidden = client.post(
        '/v1/tickets/check-in',
        headers=other_org_headers,
        json={'qr_code': t2['qr_code']},
    )
    assert forbidden.status_code == 403

    # Invalid QR returns 404 with invalid outcome.
    invalid = client.post(
        '/v1/tickets/check-in',
        headers=org_headers,
        json={'qr_code': 'EP:FAKE:0000'},
    )
    assert invalid.status_code == 404
    assert invalid.json()['result'] == 'invalid'

    # Valid scan checks attendee in and updates checked_in_count.
    checked = client.post(
        '/v1/tickets/check-in',
        headers=org_headers,
        json={'qr_code': t2['qr_code'], 'event_id': event_id},
    )
    assert checked.status_code == 200
    assert checked.json()['result'] == 'checked_in'
    assert checked.json()['ticket']['status'] == 'checked_in'
    assert checked.json()['ticket']['attendee_name'] == 'Maya Two'

    # Duplicate scan is prevented.
    dup_scan = client.post(
        '/v1/tickets/check-in',
        headers=org_headers,
        json={'qr_code': t2['qr_code'], 'event_id': event_id},
    )
    assert dup_scan.status_code == 409
    assert dup_scan.json()['result'] == 'already_checked_in'

    # Checked-in ticket cannot be cancelled.
    cancel_after = client.post(f"/v1/tickets/{t2['id']}/cancel", headers=att2_headers)
    assert cancel_after.status_code == 409

    # Live check-in count reflected on event endpoint.
    ev_after = client.get(f'/v1/events/{event_id}').json()
    assert ev_after['checked_in_count'] == 1
    assert ev_after['booked_count'] == 1

    # My tickets lists reservations.
    my_tickets = client.get('/v1/tickets/me', headers=att2_headers)
    assert my_tickets.status_code == 200
    assert len(my_tickets.json()) == 1
