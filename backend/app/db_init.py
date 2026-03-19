"""Database initialization script. Run with: uv run python -m app.db_init"""

# Import all models so SQLModel.metadata knows about them
from app.models.family import Family  # noqa: F401
from app.models.pet import Pet  # noqa: F401
from app.models.task import Task, TaskCompletion  # noqa: F401
from app.models.user import User  # noqa: F401

from app.core.database import create_db_and_tables

if __name__ == "__main__":
    create_db_and_tables()
    print("Database tables created.")
