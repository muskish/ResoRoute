import uuid
import enum

from sqlalchemy import Column, String, Float, Enum, DateTime, ForeignKey, func, ARRAY
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.models.base import Base


class TaskStatus(str, enum.Enum):
    pending     = "pending"
    dispatched  = "dispatched"
    in_progress = "in_progress"
    completed   = "completed"
    cancelled   = "cancelled"


class TaskPriority(str, enum.Enum):
    critical = "critical"
    high     = "high"
    medium   = "medium"
    low      = "low"


class Task(Base):
    __tablename__ = "tasks"

    id                    = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    title                 = Column(String(200), nullable=False)
    description           = Column(String, nullable=False)
    priority              = Column(Enum(TaskPriority), nullable=True)    # filled by AI after triage
    req_skills            = Column(ARRAY(String), nullable=False, default=[])
    lat                   = Column(Float, nullable=False)
    lng                   = Column(Float, nullable=False)
    reported_by           = Column(String(200), nullable=True)   # name of whoever filed the report
    reporter_id           = Column(UUID(as_uuid=True), ForeignKey("volunteers.id"), nullable=True)  # exclude from dispatch
    status                = Column(Enum(TaskStatus), default=TaskStatus.pending, nullable=False)
    assigned_volunteer_id = Column(UUID(as_uuid=True), ForeignKey("volunteers.id"), nullable=True)
    created_at            = Column(DateTime(timezone=True), server_default=func.now())

    assigned_volunteer    = relationship(
        "Volunteer",
        back_populates="tasks",
        foreign_keys=[assigned_volunteer_id],   # disambiguate from reporter_id
    )
    dispatch_logs         = relationship("DispatchLog", back_populates="task")
