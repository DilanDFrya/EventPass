from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.deps import require_super_admin
from app.models import User
from app.schemas import (
    AdminCreateUserRequest,
    AdminUpdateUserRequest,
    UserResponse,
    UserRole,
)
from app.security import hash_password

router = APIRouter(prefix='/admin', tags=['Super Admin'])


@router.get('/users', response_model=list[UserResponse])
def list_users(
    role: UserRole | None = Query(default=None),
    search: str | None = Query(default=None),
    _admin: User = Depends(require_super_admin),
    db: Session = Depends(get_db),
) -> list[UserResponse]:
    stmt = select(User).order_by(User.created_at.desc())
    if role is not None:
        stmt = stmt.where(User.role == role)
    if search is not None and search.strip():
        term = f'%{search.strip()}%'
        stmt = stmt.where(
            or_(
                User.name.ilike(term),
                User.email.ilike(term),
                User.department.ilike(term),
            )
        )
    users = db.scalars(stmt).all()
    return [UserResponse.model_validate(user) for user in users]


@router.post(
    '/users',
    response_model=UserResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_user(
    payload: AdminCreateUserRequest,
    _admin: User = Depends(require_super_admin),
    db: Session = Depends(get_db),
) -> UserResponse:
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
        role=payload.role,
        department=payload.department,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return UserResponse.model_validate(user)


@router.patch('/users/{user_id}', response_model=UserResponse)
def update_user(
    user_id: str,
    payload: AdminUpdateUserRequest,
    admin: User = Depends(require_super_admin),
    db: Session = Depends(get_db),
) -> UserResponse:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='User not found.',
        )

    if 'name' in payload.model_fields_set and payload.name is not None:
        user.name = payload.name
    if 'department' in payload.model_fields_set:
        user.department = payload.department
    if 'role' in payload.model_fields_set and payload.role is not None:
        if user.id == admin.id and payload.role != 'super_admin':
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail='You cannot remove your own Super Admin role.',
            )
        user.role = payload.role
    if 'password' in payload.model_fields_set and payload.password is not None:
        user.password_hash = hash_password(payload.password)

    db.commit()
    db.refresh(user)
    return UserResponse.model_validate(user)


@router.delete('/users/{user_id}', status_code=status.HTTP_204_NO_CONTENT)
def delete_user(
    user_id: str,
    admin: User = Depends(require_super_admin),
    db: Session = Depends(get_db),
) -> Response:
    if user_id == admin.id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail='You cannot delete your own Super Admin account.',
        )

    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='User not found.',
        )

    db.delete(user)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
