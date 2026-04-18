import json
from utils.gemini_client import generate_json
from schemas.triage_schema import TriageResult

TRIAGE_SYSTEM_PROMPT = """
You are a disaster triage AI. Analyze the emergency description and extract structured data.
Return ONLY valid JSON matching this exact schema:

{
  "priority": "<critical | high | medium | low>",
  "required_skills": ["<skill>"],
  "incident_type": "<medical | rescue | logistics | shelter | other>",
  "estimated_people_affected": <integer or null>
}

Priority rules:
- critical: Immediate life-threatening danger (fire, collapse, severe injury, drowning).
- high: Urgent but not immediately fatal. Needs response within 15 minutes.
- medium: Needs attention within the hour.
- low: Informational, supply requests, non-urgent welfare checks.

Valid skills: medical, heavy_lifting, rescue, driving, counseling, logistics, communication.
"""


async def run_triage_agent(description: str) -> TriageResult:
    raw = await generate_json(TRIAGE_SYSTEM_PROMPT, description)
    try:
        data = json.loads(raw)
        return TriageResult(**data)
    except Exception as e:
        print(f"Triage parse error: {e} | raw: {raw}")
        # Safe fallback — treat as critical rescue
        return TriageResult(
            priority="high",
            required_skills=["rescue"],
            incident_type="other",
            estimated_people_affected=None,
        )
