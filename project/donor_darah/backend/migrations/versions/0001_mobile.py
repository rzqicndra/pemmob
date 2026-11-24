from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.mysql import MEDIUMBLOB

revision = "0001_mobile"
down_revision = None
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "mobile_sessions",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("user_id", sa.Integer, nullable=False, index=True),
        sa.Column("refresh_hash", sa.String(64), nullable=False),
        sa.Column("credential_hash", sa.String(64), nullable=False),
        sa.Column("expires_at", sa.DateTime, nullable=False, index=True),
    )
    op.create_table(
        "mobile_challenges",
        sa.Column("key_id", sa.String(64), primary_key=True),
        sa.Column("digest", sa.String(64), nullable=False),
        sa.Column("tries", sa.Integer),
        sa.Column("expires_at", sa.DateTime, nullable=False),
    )
    op.create_table(
        "mobile_limits",
        sa.Column("key_id", sa.String(64), primary_key=True),
        sa.Column("hits", sa.Integer),
        sa.Column("until_at", sa.DateTime, nullable=False),
    )
    op.create_table(
        "mobile_actions",
        sa.Column("key_id", sa.String(64), primary_key=True),
        sa.Column("digest", sa.String(64), nullable=False),
        sa.Column("result_id", sa.Integer),
    )
    op.create_table(
        "mobile_request_files",
        sa.Column("request_id", sa.Integer, primary_key=True),
        sa.Column("mime", sa.String(40), nullable=False),
        sa.Column(
            "body", sa.LargeBinary().with_variant(MEDIUMBLOB(), "mysql"), nullable=False
        ),
    )


def downgrade():
    for name in (
        "mobile_request_files",
        "mobile_actions",
        "mobile_limits",
        "mobile_challenges",
        "mobile_sessions",
    ):
        op.drop_table(name)
