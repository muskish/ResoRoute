from pydantic import BaseModel
from typing import Optional


class TriageResult(BaseModel):
    priority: str                       # critical | high | medium | low
    required_skills: list[str]
    incident_type: str                  # medical | rescue | logistics | shelter | other
    estimated_people_affected: Optional[int] = None
