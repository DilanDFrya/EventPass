from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.deps import require_organizer
from app.models import Event, Ticket, User
from app.schemas import (
    CreateEventRequest,
    EventCategory,
    EventResponse,
    UpdateEventRequest,
)
from app.security import ensure_utc

router = APIRouter(prefix='/events', tags=['Events'])


def _checked_in_counts_map(db: Session, event_ids: list[str]) -> dict[str, int]:
    if not event_ids:
        return {}
    rows = db.execute(
        select(Ticket.event_id, func.count(Ticket.id))
        .where(
            Ticket.event_id.in_(event_ids),
            Ticket.status == 'checked_in',
        )
        .group_by(Ticket.event_id)
    ).all()
    return {event_id: count for event_id, count in rows}


def _to_response(event: Event, *, checked_in_count: int = 0) -> EventResponse:
    remaining = max(event.capacity - event.booked_count, 0)
    organizer = event.organizer
    return EventResponse(
        id=event.id,
        title=event.title,
        description=event.description,
        category=event.category,  # type: ignore[arg-type]
        venue=event.venue,
        start_time=ensure_utc(event.start_time),
        end_time=ensure_utc(event.end_time) if event.end_time else None,
        capacity=event.capacity,
        booked_count=event.booked_count,
        checked_in_count=checked_in_count,
        remaining_seats=remaining,
        banner_url=event.banner_url,
        status=event.status,  # type: ignore[arg-type]
        organizer_id=event.organizer_id,
        organizer_name=organizer.name if organizer else 'EventPass Organizer',
        organizer_department=organizer.department if organizer else None,
        created_at=ensure_utc(event.created_at),
        updated_at=ensure_utc(event.updated_at),
    )


def _get_owned_event_or_error(
    event_id: str,
    organizer: User,
    db: Session,
) -> Event:
    event = db.scalar(
        select(Event)
        .options(joinedload(Event.organizer))
        .where(Event.id == event_id)
    )
    if event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='Event not found.',
        )
    if event.organizer_id != organizer.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='You can only manage your own events.',
        )
    return event


@router.get('', response_model=list[EventResponse])
def list_events(
    q: str | None = Query(default=None, max_length=120),
    category: EventCategory | None = Query(default=None),
    date_from: datetime | None = Query(default=None),
    date_to: datetime | None = Query(default=None),
    available_only: bool = Query(default=False),
    include_cancelled: bool = Query(default=False),
    db: Session = Depends(get_db),
) -> list[EventResponse]:
    stmt = select(Event).options(joinedload(Event.organizer))

    if not include_cancelled:
        stmt = stmt.where(Event.status == 'active')

    if category is not None:
        stmt = stmt.where(Event.category == category)

    if q is not None and q.strip():
        pattern = f'%{q.strip()}%'
        stmt = stmt.where(
            or_(
                Event.title.ilike(pattern),
                Event.description.ilike(pattern),
                Event.venue.ilike(pattern),
            )
        )

    if date_from is not None:
        stmt = stmt.where(Event.start_time >= ensure_utc(date_from))

    if date_to is not None:
        stmt = stmt.where(Event.start_time <= ensure_utc(date_to))

    if available_only:
        stmt = stmt.where(Event.booked_count < Event.capacity)

    stmt = stmt.order_by(Event.start_time.asc())
    events = db.scalars(stmt).all()
    counts = _checked_in_counts_map(db, [event.id for event in events])
    return [
        _to_response(event, checked_in_count=counts.get(event.id, 0))
        for event in events
    ]


@router.get('/mine', response_model=list[EventResponse])
def list_my_events(
    current_user: User = Depends(require_organizer),
    db: Session = Depends(get_db),
) -> list[EventResponse]:
    stmt = (
        select(Event)
        .options(joinedload(Event.organizer))
        .where(Event.organizer_id == current_user.id)
        .order_by(Event.start_time.asc())
    )
    events = db.scalars(stmt).all()
    counts = _checked_in_counts_map(db, [event.id for event in events])
    return [
        _to_response(event, checked_in_count=counts.get(event.id, 0))
        for event in events
    ]


@router.get('/{event_id}', response_model=EventResponse)
def get_event(
    event_id: str,
    db: Session = Depends(get_db),
) -> EventResponse:
    event = db.scalar(
        select(Event)
        .options(joinedload(Event.organizer))
        .where(Event.id == event_id)
    )
    if event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='Event not found.',
        )
    counts = _checked_in_counts_map(db, [event.id])
    return _to_response(event, checked_in_count=counts.get(event.id, 0))


@router.post(
    '',
    response_model=EventResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_event(
    payload: CreateEventRequest,
    organizer: User = Depends(require_organizer),
    db: Session = Depends(get_db),
) -> EventResponse:
    start_time = ensure_utc(payload.start_time)
    end_time = ensure_utc(payload.end_time) if payload.end_time else None

    if end_time is not None and end_time <= start_time:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail='End time must be after start time.',
        )

    event = Event(
        organizer_id=organizer.id,
        title=payload.title,
        description=payload.description,
        category=payload.category,
        venue=payload.venue,
        start_time=start_time,
        end_time=end_time,
        capacity=payload.capacity,
        banner_url=payload.banner_url,
    )
    db.add(event)
    db.commit()
    db.refresh(event)

    loaded = db.scalar(
        select(Event)
        .options(joinedload(Event.organizer))
        .where(Event.id == event.id)
    )
    assert loaded is not None
    return _to_response(loaded)


@router.patch('/{event_id}', response_model=EventResponse)
def update_event(
    event_id: str,
    payload: UpdateEventRequest,
    organizer: User = Depends(require_organizer),
    db: Session = Depends(get_db),
) -> EventResponse:
    event = _get_owned_event_or_error(event_id, organizer, db)
    fields_set = payload.model_fields_set

    if 'title' in fields_set and payload.title is not None:
        event.title = payload.title
    if 'description' in fields_set and payload.description is not None:
        event.description = payload.description
    if 'category' in fields_set and payload.category is not None:
        event.category = payload.category
    if 'venue' in fields_set and payload.venue is not None:
        event.venue = payload.venue
    if 'banner_url' in fields_set:
        event.banner_url = payload.banner_url
    if 'status' in fields_set and payload.status is not None:
        event.status = payload.status

    new_start = (
        ensure_utc(payload.start_time)
        if 'start_time' in fields_set and payload.start_time is not None
        else ensure_utc(event.start_time)
    )
    if 'end_time' in fields_set:
        new_end = ensure_utc(payload.end_time) if payload.end_time else None
    else:
        new_end = ensure_utc(event.end_time) if event.end_time else None

    if new_end is not None and new_end <= new_start:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail='End time must be after start time.',
        )
    event.start_time = new_start
    event.end_time = new_end

    if 'capacity' in fields_set and payload.capacity is not None:
        if payload.capacity < event.booked_count:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f'Capacity cannot be less than booked seats ({event.booked_count}).',
            )
        event.capacity = payload.capacity

    db.commit()
    db.refresh(event)
    counts = _checked_in_counts_map(db, [event.id])
    return _to_response(event, checked_in_count=counts.get(event.id, 0))


@router.post('/{event_id}/cancel', response_model=EventResponse)
def cancel_event(
    event_id: str,
    organizer: User = Depends(require_organizer),
    db: Session = Depends(get_db),
) -> EventResponse:
    event = _get_owned_event_or_error(event_id, organizer, db)
    event.status = 'cancelled'
    db.commit()
    db.refresh(event)
    counts = _checked_in_counts_map(db, [event.id])
    return _to_response(event, checked_in_count=counts.get(event.id, 0))


@router.delete('/{event_id}', status_code=status.HTTP_204_NO_CONTENT)
def delete_event(
    event_id: str,
    organizer: User = Depends(require_organizer),
    db: Session = Depends(get_db),
) -> Response:
    event = _get_owned_event_or_error(event_id, organizer, db)
    db.delete(event)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
