import json
import os
from schemas.triage import TriageResult
from utils.gemini_client import generate_json

TRIAGE_SYSTEM_PROMPT = """\
You are a disaster triage AI. Analyze the emergency description and return ONLY valid JSON.
Do NOT include any explanation or markdown fences.

Priority Rules:
- critical: Immediate life-threatening danger (fire, structural collapse, severe medical).
- high: Urgent but not immediately fatal.
- medium: Needs attention within the hour.
- low: Informational, supply needs, non-urgent. If the text is SPAM, NONSENSE, or NOT AN EMERGENCY, set priority to 'low', incident_type to 'other', and required_skills to [].

Incident types: medical | rescue | logistics | shelter | other
Skill options: medical, heavy_lifting, rescue, driving, counseling, logistics, communication

Return this exact schema:
{
  "priority": "<critical | high | medium | low>",
  "required_skills": ["<skill1>", "<skill2>"],
  "incident_type": "<type>",
  "estimated_people_affected": <integer or null>
}
"""

# Mock used when no GOOGLE_API_KEY is set (dev / CI mode)
_MOCK_TRIAGE = TriageResult(
    priority="critical",
    required_skills=["medical", "rescue"],
    incident_type="rescue",
    estimated_people_affected=3,
)


async def run_triage_agent(task_description: str) -> TriageResult:
    """
    Passes raw emergency text to Gemini 2.5 Flash and returns a structured TriageResult.
    Falls back gracefully to a mock result if no API key is configured.
    """
    if not os.environ.get("GOOGLE_API_KEY"):
        print("[triage_agent] WARNING: No GOOGLE_API_KEY - returning mock triage result.")
        return _MOCK_TRIAGE

    try:
        raw_json = await generate_json(
            system_prompt=TRIAGE_SYSTEM_PROMPT,
            user_message=task_description,
            response_schema=TriageResult,
        )
        data = json.loads(raw_json)
        return TriageResult(**data)
    except Exception as e:
        print(f"[triage_agent] Gemini call failed: {e} - returning mock triage result.")
        return _MOCK_TRIAGE
