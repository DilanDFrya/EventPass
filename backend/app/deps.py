from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import User
from app.security import decode_token

_bearer_scheme = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
    db: Session = Depends(get_db),
) -> User:
    if credentials is None or credentials.scheme.lower() != 'bearer':
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='Authentication required.',
        )

    payload = decode_token(credentials.credentials, expected_type='access')
    if payload is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='Invalid or expired access token.',
        )

    user = db.get(User, payload['sub'])
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='User account no longer exists.',
        )
    return user


def require_organizer(current_user: User = Depends(get_current_user)) -> User:
    """Reusable role guard for Phase 3–4 organizer-only endpoints."""
    if current_user.role != 'organizer':
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='Organizer role is required for this action.',
        )
    return current_user


def require_super_admin(current_user: User = Depends(get_current_user)) -> User:
    """Role guard for Super Admin user-management endpoints."""
    if current_user.role != 'super_admin':
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='Super Admin role is required for this action.',
        )
    return current_user
