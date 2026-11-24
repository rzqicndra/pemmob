"""Outbox untuk pengiriman OTP melalui Laravel."""
from alembic import op
import sqlalchemy as sa
revision = "0002_mobile_mail"
down_revision = "0001_mobile"


def upgrade():
    op.create_table("mobile_mail_outbox",
        sa.Column("key_id", sa.String(64), primary_key=True),
        sa.Column("digest", sa.String(64), nullable=False),
        sa.Column("payload", sa.LargeBinary, nullable=False),
        sa.Column("available_at", sa.DateTime, nullable=False, index=True),
        sa.Column("expires_at", sa.DateTime, nullable=False))


def downgrade():
    op.drop_table("mobile_mail_outbox")
