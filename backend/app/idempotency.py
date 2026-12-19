import json
from typing import Any

from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.models import ProcessedOp


def get_idempotent_replay(
    db: Session,
    *,
    op_id: str | None,
    user_id: str,
    op_type: str,
) -> JSONResponse | None:
    """Returns a previously stored JSON response if `op_id` was already processed."""
    if not op_id:
        return None
    cleaned = op_id.strip()
    if not cleaned:
        return None

    record = db.get(ProcessedOp, cleaned)
    if record is None or record.user_id != user_id or record.op_type != op_type:
        return None

    return JSONResponse(
        status_code=record.status_code,
        content=json.loads(record.response_json),
        headers={'X-Idempotent-Replay': 'true'},
    )


def record_processed_op(
    db: Session,
    *,
    op_id: str | None,
    user_id: str,
    op_type: str,
    status_code: int,
    payload: dict[str, Any],
) -> None:
    """Persists an operation outcome for safe offline outbox replays."""
    if not op_id:
        return
    cleaned = op_id.strip()
    if not cleaned:
        return
    if db.get(ProcessedOp, cleaned) is not None:
        return

    db.add(
        ProcessedOp(
            op_id=cleaned,
            user_id=user_id,
            op_type=op_type,
            status_code=status_code,
            response_json=json.dumps(payload),
        )
    )
