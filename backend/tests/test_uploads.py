from collections.abc import Generator
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import StaticPool, create_engine
from sqlalchemy.orm import Session, sessionmaker

from app.database import Base, get_db
from app.main import app
from app.routers import uploads


@pytest.fixture()
def client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Generator[TestClient, None, None]:
    monkeypatch.setattr(uploads, 'UPLOADS_DIR', tmp_path)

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


def _auth(client: TestClient) -> dict[str, str]:
    res = client.post(
        '/v1/auth/register',
        json={
            'name': 'Uploader',
            'email': 'uploader@campus.edu',
            'password': 'password123',
            'role': 'organizer',
        },
    )
    assert res.status_code == 201
    return {'Authorization': f"Bearer {res.json()['access_token']}"}


def test_upload_image_validation_and_auth(client: TestClient) -> None:
    png_bytes = b'\x89PNG\r\n\x1a\n' + b'\x00' * 32

    # Unauthenticated blocked.
    unauth = client.post(
        '/v1/uploads',
        files={'file': ('banner.png', png_bytes, 'image/png')},
    )
    assert unauth.status_code == 401

    headers = _auth(client)

    # Unsupported file type rejected.
    bad = client.post(
        '/v1/uploads',
        headers=headers,
        files={'file': ('script.txt', b'hello', 'text/plain')},
    )
    assert bad.status_code == 400

    # Valid PNG accepted.
    ok = client.post(
        '/v1/uploads',
        headers=headers,
        files={'file': ('banner.png', png_bytes, 'image/png')},
    )
    assert ok.status_code == 201
    body = ok.json()
    assert body['filename'].endswith('.png')
    assert body['size_bytes'] == len(png_bytes)
    assert '/uploads/' in body['url']

    # Oversized image rejected.
    too_big = b'\xff\xd8\xff\xe0' + (b'\x00' * (uploads.MAX_UPLOAD_BYTES + 10))
    big = client.post(
        '/v1/uploads',
        headers=headers,
        files={'file': ('huge.jpg', too_big, 'image/jpeg')},
    )
    assert big.status_code == 413
