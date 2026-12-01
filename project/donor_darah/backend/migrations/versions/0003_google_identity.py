"""Tautan identitas Google ke akun website."""
from alembic import op
import sqlalchemy as sa

revision = "0003_google_identity"
down_revision = "0002_mobile_mail"


def upgrade():
    op.create_table(
        "mobile_google_identities",
        sa.Column("subject_hash", sa.String(64), primary_key=True),
        sa.Column("user_id", sa.Integer(), unique=True, nullable=False),
    )


def downgrade():
    op.drop_table("mobile_google_identities")
