import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, HTTPException, Request, UploadFile, status
from pydantic import BaseModel

from app.deps import get_current_user
from app.models import User

router = APIRouter(prefix='/uploads', tags=['Uploads'])

UPLOADS_DIR = Path(__file__).resolve().parent.parent.parent / 'uploads'
MAX_UPLOAD_BYTES = 5 * 1024 * 1024  # 5 MB

_ALLOWED_CONTENT_TYPES: dict[str, str] = {
    'image/jpeg': '.jpg',
    'image/jpg': '.jpg',
    'image/png': '.png',
    'image/webp': '.webp',
}


class UploadResponse(BaseModel):
    url: str
    filename: str
    content_type: str
    size_bytes: int


def ensure_uploads_dir() -> Path:
    UPLOADS_DIR.mkdir(parents=True, exist_ok=True)
    return UPLOADS_DIR


@router.post(
    '',
    response_model=UploadResponse,
    status_code=status.HTTP_201_CREATED,
)
async def upload_image(
    request: Request,
    file: UploadFile = File(...),
    _current_user: User = Depends(get_current_user),
) -> UploadResponse:
    content_type = (file.content_type or '').lower().split(';')[0].strip()
    ext = _ALLOWED_CONTENT_TYPES.get(content_type)
    if ext is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail='Unsupported image type. Use JPEG, PNG, or WebP.',
        )

    data = await file.read(MAX_UPLOAD_BYTES + 1)
    if len(data) == 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail='Uploaded file is empty.',
        )
    if len(data) > MAX_UPLOAD_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_CONTENT_TOO_LARGE,
            detail='Image must be 5 MB or smaller.',
        )

    uploads_dir = ensure_uploads_dir()
    filename = f'{uuid.uuid4().hex}{ext}'
    target_path = uploads_dir / filename
    target_path.write_bytes(data)

    base_url = str(request.base_url).rstrip('/')
    return UploadResponse(
        url=f'{base_url}/uploads/{filename}',
        filename=filename,
        content_type=content_type,
        size_bytes=len(data),
    )
