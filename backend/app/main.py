from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import get_settings
from app.database import get_db, init_db
from app.routers import admin, auth, dashboard, events, tickets, uploads


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    init_db()
    uploads.ensure_uploads_dir()
    yield


def create_app() -> FastAPI:
    settings = get_settings()

    app = FastAPI(
        title=settings.app_name,
        version='0.1.0',
        lifespan=lifespan,
    )

    cors_origins = settings.cors_origin_list
    app.add_middleware(
        CORSMiddleware,
        allow_origins=cors_origins,
        allow_credentials='*' not in cors_origins,
        allow_methods=['*'],
        allow_headers=['*'],
    )

    @app.exception_handler(HTTPException)
    async def _http_exception_handler(
        _request: Request,
        exc: HTTPException,
    ) -> JSONResponse:
        message = exc.detail if isinstance(exc.detail, str) else str(exc.detail)
        return JSONResponse(
            status_code=exc.status_code,
            content={'message': message, 'detail': exc.detail},
        )

    @app.exception_handler(RequestValidationError)
    async def _validation_exception_handler(
        _request: Request,
        exc: RequestValidationError,
    ) -> JSONResponse:
        first_error = exc.errors()[0] if exc.errors() else None
        message = (
            first_error.get('msg', 'Invalid request payload.')
            if first_error
            else 'Invalid request payload.'
        )
        return JSONResponse(
            status_code=422,
            content={'message': message, 'errors': exc.errors()},
        )

    @app.get('/health', tags=['Health'])
    def health(db: Session = Depends(get_db)) -> dict[str, str]:
        db.execute(text('SELECT 1'))
        return {
            'status': 'ok',
            'service': settings.app_name,
            'database': 'ok',
        }

    uploads.ensure_uploads_dir()
    app.mount('/uploads', StaticFiles(directory=str(uploads.UPLOADS_DIR)), name='uploads')

    app.include_router(auth.router, prefix=settings.api_prefix)
    app.include_router(admin.router, prefix=settings.api_prefix)
    app.include_router(events.router, prefix=settings.api_prefix)
    app.include_router(tickets.router, prefix=settings.api_prefix)
    app.include_router(uploads.router, prefix=settings.api_prefix)
    app.include_router(dashboard.router)
    return app


app = create_app()
