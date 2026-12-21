"""Seed local development users and sample campus events into EventPass DB.

Safe to run multiple times (skips existing emails and titles).
Usage (from backend/):
    ./.venv/Scripts/python.exe seed.py
"""

from datetime import datetime, timedelta, timezone

from sqlalchemy import select

from app.database import SessionLocal, init_db
from app.models import Event, User
from app.security import hash_password

DEMO_USERS = [
    {
        'name': 'Super Admin',
        'email': 'admin@eventpass.dev',
        'password': 'SuperAdmin123!',
        'role': 'super_admin',
        'department': 'Administration',
    },
    {
        'name': 'Sara Organizer',
        'email': 'organizer@eventpass.dev',
        'password': 'Organizer123!',
        'role': 'organizer',
        'department': 'Computer Science',
    },
    {
        'name': 'Alan Student',
        'email': 'attendee@eventpass.dev',
        'password': 'Attendee123!',
        'role': 'attendee',
        'department': 'Software Engineering',
    },
]


def _sample_events(organizer_id: str) -> list[dict]:
    now = datetime.now(timezone.utc).replace(minute=0, second=0, microsecond=0)
    return [
        {
            'organizer_id': organizer_id,
            'title': 'Flutter & Riverpod Architecture Lab',
            'description': (
                'Hands-on session covering feature-first Flutter architecture, '
                'Riverpod state management, GoRouter navigation guards, and '
                'offline-first design patterns for mobile apps.'
            ),
            'category': 'workshops',
            'venue': 'Engineering Building, Lab 204',
            'start_time': now + timedelta(hours=4),
            'end_time': now + timedelta(hours=6),
            'capacity': 40,
            'booked_count': 28,
            'banner_url': None,
        },
        {
            'organizer_id': organizer_id,
            'title': 'AI & Edge Computing Summit 2026',
            'description': (
                'Join faculty researchers and industry engineers to explore '
                'on-device machine learning, FastAPI microservices, and real-time '
                'mobile inference pipelines.'
            ),
            'category': 'tech',
            'venue': 'Main Auditorium, Hall A',
            'start_time': now + timedelta(days=2, hours=10),
            'end_time': now + timedelta(days=2, hours=13),
            'capacity': 150,
            'booked_count': 112,
            'banner_url': None,
        },
        {
            'organizer_id': organizer_id,
            'title': 'Campus 5v5 Football Championship',
            'description': (
                'Annual inter-department evening football tournament. Bring your '
                'student ID and arrive 20 minutes early for check-in at the gate.'
            ),
            'category': 'sports',
            'venue': 'University Sports Complex, Field 1',
            'start_time': now + timedelta(days=3, hours=16),
            'end_time': now + timedelta(days=3, hours=19),
            'capacity': 80,
            'booked_count': 80,
            'banner_url': None,
        },
        {
            'organizer_id': organizer_id,
            'title': 'Cybersecurity & Mobile TLS Seminar',
            'description': (
                'Practical seminar on JWT refresh flows, secure keystores, '
                'certificate pinning, and defending REST APIs against common attacks.'
            ),
            'category': 'seminars',
            'venue': 'Computer Science Center, Room 101',
            'start_time': now + timedelta(days=5, hours=11),
            'end_time': now + timedelta(days=5, hours=12, minutes=30),
            'capacity': 60,
            'booked_count': 19,
            'banner_url': None,
        },
        {
            'organizer_id': organizer_id,
            'title': 'UI/UX Prototyping Sprint',
            'description': (
                'Collaborative workshop focused on Material 3 design systems, '
                'RTL layout mirroring for Kurdish and Arabic, and accessibility.'
            ),
            'category': 'workshops',
            'venue': 'Design Studio, Floor 3',
            'start_time': now + timedelta(days=10, hours=14),
            'end_time': now + timedelta(days=10, hours=16, minutes=30),
            'capacity': 30,
            'booked_count': 11,
            'banner_url': None,
        },
        {
            'organizer_id': organizer_id,
            'title': 'Cloud Native & FastAPI Meetup',
            'description': (
                'Monthly developer meetup featuring lightning talks on SQLAlchemy, '
                'PostgreSQL indexing, background sync queues, and container deploys.'
            ),
            'category': 'tech',
            'venue': 'Innovation Hub, Floor 2',
            'start_time': now + timedelta(days=14, hours=17),
            'end_time': now + timedelta(days=14, hours=19),
            'capacity': 75,
            'booked_count': 34,
            'banner_url': None,
        },
    ]


def seed_all() -> None:
    init_db()
    with SessionLocal() as db:
        created_users = 0
        for entry in DEMO_USERS:
            existing = db.scalar(select(User).where(User.email == entry['email']))
            if existing is not None:
                print(f"Skipping existing user: {entry['email']} ({existing.role})")
                continue

            db.add(
                User(
                    name=entry['name'],
                    email=entry['email'],
                    password_hash=hash_password(entry['password']),
                    role=entry['role'],
                    department=entry['department'],
                )
            )
            created_users += 1
            print(f"Created {entry['role']}: {entry['email']}")

        db.commit()

        organizer = db.scalar(
            select(User).where(User.email == 'organizer@eventpass.dev')
        )
        created_events = 0
        if organizer is not None:
            for item in _sample_events(organizer.id):
                existing_event = db.scalar(
                    select(Event).where(
                        Event.title == item['title'],
                        Event.organizer_id == organizer.id,
                    )
                )
                if existing_event is not None:
                    print(f"Skipping existing event: {item['title']}")
                    continue
                db.add(Event(**item))
                created_events += 1
                print(f"Created event: {item['title']} ({item['category']})")
            db.commit()

        print(
            f'Done. Created {created_users} user(s) and {created_events} event(s).'
        )


if __name__ == '__main__':
    seed_all()
