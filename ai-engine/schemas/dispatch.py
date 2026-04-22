from pydantic import BaseModel
from typing import Optional


class DispatchResult(BaseModel):
    assigned_volunteer_id: Optional[str] = None
    estimated_eta_seconds: Optional[int] = None
    ai_reasoning_log: str
