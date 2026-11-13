from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """URL koneksi berasal dari environment Docker Compose."""

    database_url: str


settings = Settings()
