from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime configuration loaded from environment variables or `.env`."""

    model_config = SettingsConfigDict(
        env_file='.env',
        env_file_encoding='utf-8',
        extra='ignore',
    )

    app_name: str = 'EventPass API'
    api_prefix: str = '/v1'

    # Default SQLite for zero-setup dev; swap to postgresql+psycopg://... for Postgres.
    database_url: str = 'sqlite:///./eventpass.db'

    # Override via JWT_SECRET_KEY env var in any shared/deployed environment.
    jwt_secret_key: str = 'dev-only-change-me-eventpass-secret-key-2026'
    jwt_algorithm: str = 'HS256'
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 14

    cors_origins: str = '*'

    @property
    def cors_origin_list(self) -> list[str]:
        raw = self.cors_origins.strip()
        if raw == '*':
            return ['*']
        return [item.strip() for item in raw.split(',') if item.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
