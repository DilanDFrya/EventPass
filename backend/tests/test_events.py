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


def _register_and_headers(
    client: TestClient,
    *,
    email: str,
    role: str,
    name: str,
) -> dict[str, str]:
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
        token = login.json()['access_token']
    else:
        token = res.json()['access_token']
    return {'Authorization': f'Bearer {token}'}


def test_events_full_crud_and_role_guards(client: TestClient) -> None:
    org_headers = _register_and_headers(
        client,
        email='org1@campus.edu',
        role='organizer',
        name='Org One',
    )
    other_org_headers = _register_and_headers(
        client,
        email='org2@campus.edu',
        role='organizer',
        name='Org Two',
    )
    attendee_headers = _register_and_headers(
        client,
        email='student@campus.edu',
        role='attendee',
        name='Student One',
    )

    start = (datetime.now(timezone.utc) + timedelta(days=2)).isoformat()
    end = (datetime.now(timezone.utc) + timedelta(days=2, hours=2)).isoformat()

    # Attendees cannot create events.
    forbidden_create = client.post(
        '/v1/events',
        headers=attendee_headers,
        json={
            'title': 'Blocked Event',
            'description': 'Should fail because caller is an attendee.',
            'category': 'tech',
            'venue': 'Room 1',
            'start_time': start,
            'capacity': 20,
        },
    )
    assert forbidden_create.status_code == 403

    # Organizer creates event.
    created = client.post(
        '/v1/events',
        headers=org_headers,
        json={
            'title': 'Flutter Workshop',
            'description': 'Hands-on building EventPass with Riverpod.',
            'category': 'workshops',
            'venue': 'Lab 204',
            'start_time': start,
            'end_time': end,
            'capacity': 30,
        },
    )
    assert created.status_code == 201
    event_id = created.json()['id']
    assert created.json()['remaining_seats'] == 30
    assert created.json()['organizer_name'] == 'Org One'

    # Invalid end_time <= start_time rejected.
    bad_time = client.post(
        '/v1/events',
        headers=org_headers,
        json={
            'title': 'Invalid Time Event',
            'description': 'End time is before start time.',
            'category': 'tech',
            'venue': 'Lab 1',
            'start_time': end,
            'end_time': start,
            'capacity': 10,
        },
    )
    assert bad_time.status_code == 400

    # Other organizer cannot edit/delete someone else's event.
    assert (
        client.patch(
            f'/v1/events/{event_id}',
            headers=other_org_headers,
            json={'title': 'Hijacked'},
        ).status_code
        == 403
    )
    assert (
        client.delete(f'/v1/events/{event_id}', headers=other_org_headers).status_code
        == 403
    )

    # Search & category filter work.
    tech_list = client.get('/v1/events', params={'category': 'tech'})
    assert tech_list.status_code == 200
    assert tech_list.json() == []

    matched = client.get(
        '/v1/events',
        params={'category': 'workshops', 'q': 'riverpod', 'available_only': 'true'},
    )
    assert matched.status_code == 200
    assert len(matched.json()) == 1
    assert matched.json()[0]['id'] == event_id

    # Owner updates event.
    updated = client.patch(
        f'/v1/events/{event_id}',
        headers=org_headers,
        json={'venue': 'Hall B', 'capacity': 50},
    )
    assert updated.status_code == 200
    assert updated.json()['venue'] == 'Hall B'
    assert updated.json()['capacity'] == 50
    assert updated.json()['remaining_seats'] == 50

    # Cancel event hides it from default feed, still visible in /mine.
    cancelled = client.post(f'/v1/events/{event_id}/cancel', headers=org_headers)
    assert cancelled.status_code == 200
    assert cancelled.json()['status'] == 'cancelled'

    assert client.get('/v1/events').json() == []
    assert len(client.get('/v1/events/mine', headers=org_headers).json()) == 1
    assert (
        len(client.get('/v1/events', params={'include_cancelled': 'true'}).json())
        == 1
    )

    # Delete event removes it completely.
    deleted = client.delete(f'/v1/events/{event_id}', headers=org_headers)
    assert deleted.status_code == 204
    assert client.get(f'/v1/events/{event_id}').status_code == 404
