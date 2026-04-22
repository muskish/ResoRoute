from pydantic import BaseModel, field_validator
from typing import List, Optional, Literal


class TriageResult(BaseModel):
    priority: Literal["critical", "high", "medium", "low"]
    required_skills: List[Literal[
        "medical", "heavy_lifting", "rescue",
        "driving", "counseling", "logistics", "communication"
    ]]
    incident_type: Literal["medical", "rescue", "logistics", "shelter", "other"]
    estimated_people_affected: Optional[int] = None   # Default prevents validation crash
