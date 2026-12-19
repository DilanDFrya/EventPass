"""Seed local development accounts into the EventPass database.

Safe to run multiple times (skips users whose email already exists).
Usage (from backend/):
    ./.venv/Scripts/python.exe seed.py
"""

from sqlalchemy import select

from app.database import SessionLocal, init_db
from app.models import User
from app.security import hash_password

DEMO_USERS = [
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


def seed_users() -> None:
    init_db()
    with SessionLocal() as db:
        created = 0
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
            created += 1
            print(f"Created {entry['role']}: {entry['email']}")

        db.commit()
        print(f'Done. Created {created} user(s).')


if __name__ == '__main__':
    seed_users()
