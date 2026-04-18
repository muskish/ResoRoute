import uuid
import enum

from sqlalchemy import Column, String, Enum, DateTime, ForeignKey, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.models.base import Base


class ActionTaken(str, enum.Enum):
    ai_dispatched       = "ai_dispatched"
    manually_overridden = "manually_overridden"
    volunteer_declined  = "volunteer_declined"
    system_reassigned   = "system_reassigned"


class DispatchLog(Base):
    __tablename__ = "dispatch_logs"

    id               = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    task_id          = Column(UUID(as_uuid=True), ForeignKey("tasks.id"), nullable=False)
    volunteer_id     = Column(UUID(as_uuid=True), ForeignKey("volunteers.id"), nullable=False)
    ai_reasoning_log = Column(String, nullable=True)
    action_taken     = Column(Enum(ActionTaken), nullable=False)
    timestamp        = Column(DateTime(timezone=True), server_default=func.now())

    task             = relationship("Task", back_populates="dispatch_logs")
    volunteer        = relationship("Volunteer", back_populates="dispatch_logs")
