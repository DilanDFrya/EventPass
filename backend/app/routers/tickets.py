import secrets
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, Header, HTTPException, status
from fastapi.responses import JSONResponse
from sqlalchemy import select, update
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.deps import get_current_user, require_organizer
from app.idempotency import get_idempotent_replay, record_processed_op
from app.models import Event, Ticket, User
from app.schemas import (
    BookTicketRequest,
    CheckInRequest,
    CheckInResponse,
    TicketResponse,
)
from app.security import ensure_utc

router = APIRouter(prefix='/tickets', tags=['Tickets'])


def _generate_qr_code(ticket_id: str) -> str:
    return f'EP:{ticket_id[:8].upper()}:{secrets.token_hex(6).upper()}'


def _to_response(ticket: Ticket) -> TicketResponse:
    event = ticket.event
    user = ticket.user
    return TicketResponse(
        id=ticket.id,
        event_id=ticket.event_id,
        user_id=ticket.user_id,
        attendee_name=user.name if user else 'Attendee',
        attendee_email=user.email if user else '',
        qr_code=ticket.qr_code,
        status=ticket.status,  # type: ignore[arg-type]
        booked_at=ensure_utc(ticket.booked_at),
        checked_in_at=(
            ensure_utc(ticket.checked_in_at) if ticket.checked_in_at else None
        ),
        cancelled_at=(
            ensure_utc(ticket.cancelled_at) if ticket.cancelled_at else None
        ),
        event_title=event.title,
        event_category=event.category,  # type: ignore[arg-type]
        event_venue=event.venue,
        event_start_time=ensure_utc(event.start_time),
        event_end_time=ensure_utc(event.end_time) if event.end_time else None,
        event_status=event.status,  # type: ignore[arg-type]
        event_banner_url=event.banner_url,
    )


def _load_ticket(
    db: Session,
    *,
    ticket_id: str | None = None,
    qr_code: str | None = None,
) -> Ticket | None:
    stmt = select(Ticket).options(
        joinedload(Ticket.event),
        joinedload(Ticket.user),
    )
    if ticket_id is not None:
        stmt = stmt.where(Ticket.id == ticket_id)
    elif qr_code is not None:
        stmt = stmt.where(Ticket.qr_code == qr_code)
    else:
        return None
    return db.scalar(stmt)


@router.post(
    '',
    response_model=TicketResponse,
    status_code=status.HTTP_201_CREATED,
)
def book_ticket(
    payload: BookTicketRequest,
    x_op_id: str | None = Header(default=None, alias='X-Op-Id'),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    replay = get_idempotent_replay(
        db,
        op_id=x_op_id,
        user_id=current_user.id,
        op_type='book_ticket',
    )
    if replay is not None:
        return replay

    event = db.get(Event, payload.event_id)
    if event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='Event not found.',
        )
    if event.status == 'cancelled':
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail='This event has been cancelled.',
        )

    existing = db.scalar(
        select(Ticket).where(
            Ticket.event_id == event.id,
            Ticket.user_id == current_user.id,
            Ticket.status.in_(['booked', 'checked_in']),
        )
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail='You already have a ticket for this event.',
        )

    reserved = db.execute(
        update(Event)
        .where(
            Event.id == event.id,
            Event.status == 'active',
            Event.booked_count < Event.capacity,
        )
        .values(booked_count=Event.booked_count + 1)
    )
    if reserved.rowcount == 0:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail='This event is sold out.',
        )

    ticket_id = str(uuid.uuid4())
    ticket = Ticket(
        id=ticket_id,
        event_id=event.id,
        user_id=current_user.id,
        qr_code=_generate_qr_code(ticket_id),
        status='booked',
    )
    db.add(ticket)
    db.flush()

    loaded = _load_ticket(db, ticket_id=ticket.id)
    assert loaded is not None
    response_body = _to_response(loaded).model_dump(mode='json')
    record_processed_op(
        db,
        op_id=x_op_id,
        user_id=current_user.id,
        op_type='book_ticket',
        status_code=status.HTTP_201_CREATED,
        payload=response_body,
    )
    db.commit()
    return JSONResponse(status_code=status.HTTP_201_CREATED, content=response_body)


@router.get('/me', response_model=list[TicketResponse])
def list_my_tickets(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[TicketResponse]:
    stmt = (
        select(Ticket)
        .join(Event, Ticket.event_id == Event.id)
        .options(joinedload(Ticket.event), joinedload(Ticket.user))
        .where(Ticket.user_id == current_user.id)
        .order_by(Event.start_time.asc())
    )
    tickets = db.scalars(stmt).all()
    return [_to_response(ticket) for ticket in tickets]


@router.get('/{ticket_id}', response_model=TicketResponse)
def get_ticket(
    ticket_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> TicketResponse:
    ticket = _load_ticket(db, ticket_id=ticket_id)
    if ticket is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='Ticket not found.',
        )
    is_owner = ticket.user_id == current_user.id
    is_event_organizer = ticket.event.organizer_id == current_user.id
    if not is_owner and not is_event_organizer:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='You do not have permission to view this ticket.',
        )
    return _to_response(ticket)


@router.post('/{ticket_id}/cancel', response_model=TicketResponse)
def cancel_ticket(
    ticket_id: str,
    x_op_id: str | None = Header(default=None, alias='X-Op-Id'),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    replay = get_idempotent_replay(
        db,
        op_id=x_op_id,
        user_id=current_user.id,
        op_type='cancel_ticket',
    )
    if replay is not None:
        return replay

    ticket = _load_ticket(db, ticket_id=ticket_id)
    if ticket is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail='Ticket not found.',
        )
    if ticket.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='You can only cancel your own tickets.',
        )
    if ticket.status == 'checked_in':
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail='Cannot cancel a ticket that has already been checked in.',
        )
    if ticket.status == 'cancelled':
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail='This ticket is already cancelled.',
        )

    now = datetime.now(timezone.utc)
    updated = db.execute(
        update(Ticket)
        .where(Ticket.id == ticket.id, Ticket.status == 'booked')
        .values(status='cancelled', cancelled_at=now)
    )
    if updated.rowcount == 0:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail='Ticket could not be cancelled.',
        )

    db.execute(
        update(Event)
        .where(Event.id == ticket.event_id, Event.booked_count > 0)
        .values(booked_count=Event.booked_count - 1)
    )
    db.flush()

    refreshed = _load_ticket(db, ticket_id=ticket.id)
    assert refreshed is not None
    response_body = _to_response(refreshed).model_dump(mode='json')
    record_processed_op(
        db,
        op_id=x_op_id,
        user_id=current_user.id,
        op_type='cancel_ticket',
        status_code=status.HTTP_200_OK,
        payload=response_body,
    )
    db.commit()
    return JSONResponse(status_code=status.HTTP_200_OK, content=response_body)


@router.post('/check-in', response_model=CheckInResponse)
def check_in_ticket(
    payload: CheckInRequest,
    x_op_id: str | None = Header(default=None, alias='X-Op-Id'),
    organizer: User = Depends(require_organizer),
    db: Session = Depends(get_db),
) -> JSONResponse:
    replay = get_idempotent_replay(
        db,
        op_id=x_op_id,
        user_id=organizer.id,
        op_type='check_in',
    )
    if replay is not None:
        return replay

    ticket = _load_ticket(db, qr_code=payload.qr_code)
    if ticket is None:
        body = CheckInResponse(
            result='invalid',
            message='Invalid ticket QR code. No matching reservation found.',
        )
        return JSONResponse(
            status_code=status.HTTP_404_NOT_FOUND,
            content=body.model_dump(mode='json'),
        )

    if ticket.event.organizer_id != organizer.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail='You can only scan tickets for your own events.',
        )

    if payload.event_id and ticket.event_id != payload.event_id:
        body = CheckInResponse(
            result='invalid',
            message=(
                f'This ticket is for "{ticket.event.title}", not the selected event.'
            ),
            ticket=_to_response(ticket),
        )
        return JSONResponse(
            status_code=status.HTTP_400_BAD_REQUEST,
            content=body.model_dump(mode='json'),
        )

    if ticket.status == 'cancelled':
        body = CheckInResponse(
            result='cancelled',
            message='This ticket was cancelled and cannot be used for entry.',
            ticket=_to_response(ticket),
        )
        return JSONResponse(
            status_code=status.HTTP_409_CONFLICT,
            content=body.model_dump(mode='json'),
        )

    if ticket.status == 'checked_in':
        body = CheckInResponse(
            result='already_checked_in',
            message='Duplicate scan blocked: this ticket has already been checked in.',
            ticket=_to_response(ticket),
        )
        return JSONResponse(
            status_code=status.HTTP_409_CONFLICT,
            content=body.model_dump(mode='json'),
        )

    now = datetime.now(timezone.utc)
    updated = db.execute(
        update(Ticket)
        .where(Ticket.id == ticket.id, Ticket.status == 'booked')
        .values(status='checked_in', checked_in_at=now)
    )
    if updated.rowcount == 0:
        refreshed = _load_ticket(db, ticket_id=ticket.id)
        body = CheckInResponse(
            result='already_checked_in',
            message='Duplicate scan blocked: this ticket has already been checked in.',
            ticket=_to_response(refreshed) if refreshed else None,
        )
        return JSONResponse(
            status_code=status.HTTP_409_CONFLICT,
            content=body.model_dump(mode='json'),
        )

    db.flush()
    refreshed = _load_ticket(db, ticket_id=ticket.id)
    assert refreshed is not None
    body = CheckInResponse(
        result='checked_in',
        message=f'{refreshed.user.name} checked in successfully.',
        ticket=_to_response(refreshed),
    )
    response_body = body.model_dump(mode='json')
    record_processed_op(
        db,
        op_id=x_op_id,
        user_id=organizer.id,
        op_type='check_in',
        status_code=status.HTTP_200_OK,
        payload=response_body,
    )
    db.commit()
    return JSONResponse(status_code=status.HTTP_200_OK, content=response_body)
