"""Initial migration

Revision ID: 982f682501ad
Revises: 
Create Date: 2026-04-25 21:26:53.189048

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '982f682501ad'
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    op.create_table(
        'volunteers',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('name', sa.String(length=100), nullable=False),
        sa.Column('phone', sa.String(length=20), nullable=False),
        sa.Column('email', sa.String(length=150), nullable=False),
        sa.Column('hashed_password', sa.String(), nullable=False),
        sa.Column('skills', sa.ARRAY(sa.String()), nullable=False),
        sa.Column('current_lat', sa.Float(), nullable=True),
        sa.Column('current_lng', sa.Float(), nullable=True),
        sa.Column('battery_level', sa.Integer(), nullable=True),
        sa.Column('status', sa.Enum('available', 'en_route', 'busy', 'offline', name='volunteerstatus'), nullable=False),
        sa.Column('last_pinged_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('fcm_token', sa.String(), nullable=True),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('email'),
        sa.UniqueConstraint('phone')
    )

    op.create_table(
        'tasks',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('title', sa.String(length=200), nullable=False),
        sa.Column('description', sa.String(), nullable=False),
        sa.Column('priority', sa.Enum('critical', 'high', 'medium', 'low', name='taskpriority'), nullable=True),
        sa.Column('req_skills', sa.ARRAY(sa.String()), nullable=False),
        sa.Column('lat', sa.Float(), nullable=False),
        sa.Column('lng', sa.Float(), nullable=False),
        sa.Column('status', sa.Enum('pending', 'dispatched', 'in_progress', 'completed', 'cancelled', name='taskstatus'), nullable=False),
        sa.Column('assigned_volunteer_id', sa.UUID(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=True),
        sa.ForeignKeyConstraint(['assigned_volunteer_id'], ['volunteers.id'], ),
        sa.PrimaryKeyConstraint('id')
    )

    op.create_table(
        'dispatch_logs',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('task_id', sa.UUID(), nullable=False),
        sa.Column('volunteer_id', sa.UUID(), nullable=False),
        sa.Column('ai_reasoning_log', sa.String(), nullable=True),
        sa.Column('action_taken', sa.Enum('ai_dispatched', 'manually_overridden', 'volunteer_declined', 'system_reassigned', name='actiontaken'), nullable=False),
        sa.Column('timestamp', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=True),
        sa.ForeignKeyConstraint(['task_id'], ['tasks.id'], ),
        sa.ForeignKeyConstraint(['volunteer_id'], ['volunteers.id'], ),
        sa.PrimaryKeyConstraint('id')
    )


def downgrade() -> None:
    """Downgrade schema."""
    op.drop_table('dispatch_logs')
    op.drop_table('tasks')
    op.drop_table('volunteers')
    
    sa.Enum(name='actiontaken').drop(op.get_bind())
    sa.Enum(name='taskstatus').drop(op.get_bind())
    sa.Enum(name='taskpriority').drop(op.get_bind())
    sa.Enum(name='volunteerstatus').drop(op.get_bind())
