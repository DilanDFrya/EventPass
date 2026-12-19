from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

UserRole = Literal['attendee', 'organizer']


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    name: str
    email: EmailStr
    role: UserRole
    department: str | None = None
    photo_url: str | None = None
    created_at: datetime


class RegisterRequest(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    email: EmailStr
    password: str = Field(min_length=6, max_length=128)
    role: UserRole = 'attendee'
    department: str | None = Field(default=None, max_length=120)

    @field_validator('name')
    @classmethod
    def _strip_name(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError('Name must be at least 2 characters.')
        return cleaned

    @field_validator('email')
    @classmethod
    def _normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()

    @field_validator('department')
    @classmethod
    def _strip_department(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None


class LoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)

    @field_validator('email')
    @classmethod
    def _normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=1)


class LogoutRequest(BaseModel):
    refresh_token: str = Field(min_length=1)


class UpdateProfileRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=120)
    department: str | None = Field(default=None, max_length=120)
    photo_url: str | None = Field(default=None, max_length=500)

    @field_validator('name')
    @classmethod
    def _strip_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError('Name must be at least 2 characters.')
        return cleaned

    @field_validator('department')
    @classmethod
    def _strip_department(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = 'bearer'


class AuthResponse(TokenResponse):
    user: UserResponse


EventCategory = Literal['tech', 'sports', 'workshops', 'seminars']
EventStatus = Literal['active', 'cancelled']


class EventResponse(BaseModel):
    id: str
    title: str
    description: str
    category: EventCategory
    venue: str
    start_time: datetime
    end_time: datetime | None = None
    capacity: int
    booked_count: int
    remaining_seats: int
    banner_url: str | None = None
    status: EventStatus
    organizer_id: str
    organizer_name: str
    organizer_department: str | None = None
    created_at: datetime
    updated_at: datetime


class CreateEventRequest(BaseModel):
    title: str = Field(min_length=3, max_length=160)
    description: str = Field(min_length=10, max_length=4000)
    category: EventCategory
    venue: str = Field(min_length=2, max_length=200)
    start_time: datetime
    end_time: datetime | None = None
    capacity: int = Field(ge=1, le=50000)
    banner_url: str | None = Field(default=None, max_length=500)

    @field_validator('title', 'description', 'venue')
    @classmethod
    def _strip_required(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError('Field cannot be blank.')
        return cleaned

    @field_validator('banner_url')
    @classmethod
    def _strip_banner_url(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None


class UpdateEventRequest(BaseModel):
    title: str | None = Field(default=None, min_length=3, max_length=160)
    description: str | None = Field(default=None, min_length=10, max_length=4000)
    category: EventCategory | None = None
    venue: str | None = Field(default=None, min_length=2, max_length=200)
    start_time: datetime | None = None
    end_time: datetime | None = None
    capacity: int | None = Field(default=None, ge=1, le=50000)
    banner_url: str | None = Field(default=None, max_length=500)
    status: EventStatus | None = None

    @field_validator('title', 'description', 'venue')
    @classmethod
    def _strip_optional(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if not cleaned:
            raise ValueError('Field cannot be blank.')
        return cleaned

    @field_validator('banner_url')
    @classmethod
    def _strip_banner_url(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None
