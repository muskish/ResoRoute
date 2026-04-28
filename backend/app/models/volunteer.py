import uuid
import enum

from sqlalchemy import Column, String, Float, Integer, Enum, ARRAY, DateTime
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.models.base import Base


class VolunteerStatus(str, enum.Enum):
    available = "available"
    en_route  = "en_route"
    busy      = "busy"
    offline   = "offline"


class Volunteer(Base):
    __tablename__ = "volunteers"

    id              = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name            = Column(String(100), nullable=False)
    phone           = Column(String(20), unique=True, nullable=False)
    email           = Column(String(150), unique=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    skills          = Column(ARRAY(String), nullable=False, default=[])
    current_lat     = Column(Float, nullable=True)
    current_lng     = Column(Float, nullable=True)
    battery_level   = Column(Integer, nullable=True)   # 0–100
    status          = Column(Enum(VolunteerStatus), default=VolunteerStatus.offline, nullable=False)
    last_pinged_at  = Column(DateTime(timezone=True), nullable=True)
    fcm_token       = Column(String, nullable=True)    # Firebase push fallback

    tasks           = relationship(
        "Task",
        back_populates="assigned_volunteer",
        foreign_keys="Task.assigned_volunteer_id",  # disambiguate from Task.reporter_id
    )

    dispatch_logs   = relationship("DispatchLog", back_populates="volunteer")
