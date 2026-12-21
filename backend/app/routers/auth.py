from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.deps import get_current_user
from app.models import RefreshToken, User
from app.schemas import (
    AuthResponse,
    LoginRequest,
    LogoutRequest,
    RefreshRequest,
    RegisterRequest,
    TokenResponse,
    UpdateProfileRequest,
    UserResponse,
)
from app.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    ensure_utc,
    hash_password,
    hash_token,
    verify_password,
)

router = APIRouter(prefix='/auth', tags=['Authentication'])


def _issue_token_pair(db: Session, user: User) -> tuple[str, str]:
    access_token = create_access_token(user_id=user.id, role=user.role)
    refresh_token, expires_at = create_refresh_token(user_id=user.id, role=user.role)

    db.add(
        RefreshToken(
            user_id=user.id,
            token_hash=hash_token(refresh_token),
            expires_at=expires_at,
        )
    )
    return access_token, refresh_token


@router.post(
    '/register',
    response_model=AuthResponse,
    status_code=status.HTTP_201_CREATED,
)
def register(payload: RegisterRequest, db: Session = Depends(get_db)) -> AuthResponse:
    existing = db.scalar(select(User).where(User.email == payload.email))
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail='An account with this email already exists.',
        )

    user = User(
        name=payload.name,
        email=payload.email,
        password_hash=hash_password(payload.password),
        role='attendee',
        department=payload.department,
    )
    db.add(user)
    db.flush()

    access_token, refresh_token = _issue_token_pair(db, user)
    db.commit()
    db.refresh(user)

    return AuthResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        user=UserResponse.model_validate(user),
    )


@router.post('/login', response_model=AuthResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> AuthResponse:
    user = db.scalar(select(User).where(User.email == payload.email))
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='Invalid email or password.',
        )

    if payload.client == 'mobile' and user.role == 'super_admin':
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='Super Admin accounts can only sign in to the web dashboard.',
        )

    access_token, refresh_token = _issue_token_pair(db, user)
    db.commit()
    db.refresh(user)

    return AuthResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        user=UserResponse.model_validate(user),
    )


@router.post('/refresh', response_model=TokenResponse)
def refresh_tokens(
    payload: RefreshRequest,
    db: Session = Depends(get_db),
) -> TokenResponse:
    decoded = decode_token(payload.refresh_token, expected_type='refresh')
    if decoded is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='Invalid or expired refresh token.',
        )

    token_hash = hash_token(payload.refresh_token)
    stored = db.scalar(
        select(RefreshToken).where(RefreshToken.token_hash == token_hash)
    )
    now = datetime.now(timezone.utc)
    if stored is None or stored.revoked or ensure_utc(stored.expires_at) <= now:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='Invalid or expired refresh token.',
        )

    user = db.get(User, decoded['sub'])
    if user is None or user.id != stored.user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail='Invalid or expired refresh token.',
        )

    # Rotate refresh token: revoke the used token and issue a fresh pair.
    stored.revoked = True
    access_token, new_refresh_token = _issue_token_pair(db, user)
    db.commit()

    return TokenResponse(
        access_token=access_token,
        refresh_token=new_refresh_token,
    )


@router.get('/me', response_model=UserResponse)
def get_me(current_user: User = Depends(get_current_user)) -> UserResponse:
    return UserResponse.model_validate(current_user)


@router.patch('/me', response_model=UserResponse)
def update_me(
    payload: UpdateProfileRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> UserResponse:
    fields_set = payload.model_fields_set
    if 'name' in fields_set and payload.name is not None:
        current_user.name = payload.name
    if 'department' in fields_set:
        current_user.department = payload.department
    if 'photo_url' in fields_set:
        current_user.photo_url = payload.photo_url

    db.commit()
    db.refresh(current_user)
    return UserResponse.model_validate(current_user)


@router.post('/logout', status_code=status.HTTP_204_NO_CONTENT)
def logout(payload: LogoutRequest, db: Session = Depends(get_db)) -> Response:
    token_hash = hash_token(payload.refresh_token)
    stored = db.scalar(
        select(RefreshToken).where(RefreshToken.token_hash == token_hash)
    )
    if stored is not None and not stored.revoked:
        stored.revoked = True
        db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
