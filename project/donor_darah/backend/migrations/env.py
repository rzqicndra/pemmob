import os
from alembic import context
from app.db import engine_for, mobile

engine = engine_for(os.environ["DATABASE_URL"])
try:
    with engine.begin() as c:
        context.configure(
            connection=c, target_metadata=mobile, version_table="mobile_alembic_version"
        )
        with context.begin_transaction():
            context.run_migrations()
finally:
    engine.dispose()
