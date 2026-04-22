from pydantic import BaseModel, EmailStr
from typing import Optional
from uuid import UUID
from datetime import datetime
from app.models.volunteer import VolunteerStatus


class VolunteerOut(BaseModel):
    id: UUID
    name: str
    email: EmailStr
    phone: str
    skills: list[str]
    current_lat: Optional[float]
    current_lng: Optional[float]
    battery_level: Optional[int]
    status: VolunteerStatus
    last_pinged_at: Optional[datetime]

    model_config = {"from_attributes": True}


class FCMTokenUpdate(BaseModel):
    fcm_token: str


class VolunteerUpdate(BaseModel):
    name: Optional[str] = None
    phone: Optional[str] = None
    skills: Optional[list[str]] = None


class LocationUpdate(BaseModel):
    volunteer_id: str
    current_lat: float
    current_lng: float
    battery_level: int
    status: VolunteerStatus
