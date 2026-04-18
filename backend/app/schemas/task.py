from pydantic import BaseModel
from typing import Optional
from uuid import UUID
from datetime import datetime
from app.models.task import TaskStatus, TaskPriority


class TaskCreate(BaseModel):
    title: str
    description: str
    lat: float
    lng: float


class TaskStatusUpdate(BaseModel):
    status: TaskStatus   # in_progress | completed


class TaskOverride(BaseModel):
    new_volunteer_id: UUID
    reason: str


class TaskOut(BaseModel):
    id: UUID
    title: str
    description: str
    priority: Optional[TaskPriority]
    req_skills: list[str]
    lat: float
    lng: float
    status: TaskStatus
    assigned_volunteer_id: Optional[UUID]
    created_at: datetime

    model_config = {"from_attributes": True}
