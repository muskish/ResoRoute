# Agentic Orchestrator (Python / Gemini 2.5 Flash)

**Lead:** Raunak
**Mission:** Build the autonomous multi-agent reasoning engine that replaces human dispatchers.

---

## Overview

This engine contains **two specialized AI agents** that work in sequence to autonomously triage incoming emergencies and dispatch the optimal volunteer. Ananya's FastAPI backend will call these agents asynchronously whenever a new task is created.

---

## Agent Architecture

### Agent 1 — Triage Agent

**Purpose:** Convert raw, unstructured emergency descriptions (text or audio transcript) into a clean, actionable JSON object.

**Input:**
```
"There's a collapsed building near Kurla station. I see at least 3 people trapped under rubble. One person is bleeding heavily."
```

**Action:**
- Pass the raw text to **Gemini 2.5 Flash** with a carefully engineered system prompt.
- The model must classify `priority` and extract a list of `required_skills`.
- Use `response_mime_type="application/json"` in the generation config to enforce structured JSON output natively (no regex stripping needed).

**Prompt Template:**
```python
TRIAGE_SYSTEM_PROMPT = """
You are a disaster triage AI. Analyze the emergency description and extract structured data.
Return ONLY valid JSON matching this schema. Do not include any explanation.

{
  "priority": "<critical | high | medium | low>",
  "required_skills": ["<skill_1>", "<skill_2>"],
  "incident_type": "<medical | rescue | logistics | shelter | other>",
  "estimated_people_affected": <integer or null>
}

Priority Rules:
- critical: Immediate life-threatening danger (fire, structural collapse, severe medical).
- high: Urgent but not immediately fatal.
- medium: Needs attention within the hour.
- low: Informational, supply needs, non-urgent.

Skill options: medical, heavy_lifting, rescue, driving, counseling, logistics, communication.
"""
```

**Output:**
```json
{
  "priority": "critical",
  "required_skills": ["medical", "heavy_lifting", "rescue"],
  "incident_type": "rescue",
  "estimated_people_affected": 3
}
```

---

### Agent 2 — Dispatcher Agent

**Purpose:** Given the Triage output and the live list of available volunteers, select the single best volunteer to dispatch.

**Input:**
1. Triage JSON (output of Agent 1).
2. Array of currently `available` volunteers fetched from the DB.

**Action (Multi-step reasoning):**

1. **Skill Filter:** Eliminate any volunteer whose `skills` array does not contain at least one of `required_skills`.
2. **Battery Filter:** For `critical` tasks, **reject any volunteer with `battery_level < 15%`**. For `high` or lower, threshold is 10%.
3. **Distance Matrix Call:** For all remaining volunteers, call the **Google Distance Matrix API** to calculate the true driving travel time (in seconds) from each volunteer's `(current_lat, current_lng)` to the task's `(lat, lng)`. Do **not** use Haversine/straight-line — road distance matters.
4. **Scoring:** Rank candidates by `travel_time_seconds` (ascending). If two volunteers have equal ETA (±60 seconds), prefer the one with higher battery.
5. **Select Top Candidate:** The volunteer with the lowest `travel_time_seconds` after filtering is dispatched.
6. **Generate `ai_reasoning_log`:** A human-readable string explaining the decision (see example below).

**Output:**
```json
{
  "assigned_volunteer_id": "UUID-of-selected-volunteer",
  "estimated_eta_seconds": 187,
  "ai_reasoning_log": "Assigned V-102 (Priya Sharma) to 'Kurla Collapse - Critical' [Task-UUID]. Reasoning: 5 volunteers matched required skills [medical, heavy_lifting]. After battery filter (>15%), 4 remained. Travel time analysis via Distance Matrix: V-102 had lowest ETA of 3m 7s (vs next candidate V-085 at 5m 12s). Battery at 78%. Optimal dispatch confirmed."
}
```

---

## Module Structure

```
ai-engine/
├── agents/
│   ├── __init__.py
│   ├── triage_agent.py       # Gemini 2.5 Flash call + prompt engineering
│   └── dispatcher_agent.py   # Skill/battery filter + Distance Matrix + ranking
├── utils/
│   ├── __init__.py
│   ├── gemini_client.py      # Singleton Google GenAI client setup
│   └── distance_matrix.py    # Google Distance Matrix API wrapper
├── schemas/
│   ├── __init__.py
│   ├── triage_schema.py      # Pydantic model for Triage output
│   └── dispatch_schema.py    # Pydantic model for Dispatch output
├── orchestrator.py           # Main entry point: triage → dispatch pipeline
├── requirements.txt
├── .env.example
└── instruction.md
```

---

## Gemini Client Implementation (`utils/gemini_client.py`)

> ⚠️ **Use the new `google-genai` SDK** (not the old `google-generativeai`). Gemini 2.5 Flash is only available via this newer library.

```python
# utils/gemini_client.py
import os
from google import genai
from google.genai import types
from dotenv import load_dotenv

load_dotenv()

# Singleton client — import this everywhere
client = genai.Client(api_key=os.environ["GOOGLE_API_KEY"])
MODEL_ID = "gemini-2.5-flash-preview-04-17"  # Use latest available Flash model

async def generate_json(system_prompt: str, user_message: str) -> str:
    """
    Calls Gemini 2.5 Flash with JSON-mode enforced.
    Returns a raw JSON string — no markdown fences.
    """
    response = client.models.generate_content(
        model=MODEL_ID,
        contents=user_message,
        config=types.GenerateContentConfig(
            system_instruction=system_prompt,
            response_mime_type="application/json",  # Forces clean JSON output
            temperature=0.1,  # Low temp for deterministic triage decisions
        ),
    )
    return response.text
```

---

## Key Functions (Interface for Ananya's Backend)

```python
# orchestrator.py

async def run_dispatch_pipeline(
    task_description: str,
    task_lat: float,
    task_lng: float,
    task_id: str,
    available_volunteers: list[dict]
) -> dict:
    """
    Full pipeline: Triage → Dispatch.
    Call this from FastAPI as a background task after POST /api/v1/tasks.
    
    Returns:
        {
          "assigned_volunteer_id": str,
          "estimated_eta_seconds": int,
          "ai_reasoning_log": str,
          "triage_result": dict
        }
    """
    triage_result = await run_triage_agent(task_description)
    dispatch_result = await run_dispatcher_agent(
        triage_result=triage_result,
        task_lat=task_lat,
        task_lng=task_lng,
        available_volunteers=available_volunteers
    )
    return {**triage_result, **dispatch_result}
```

---

## Environment Variables (`.env.example`)

```env
GOOGLE_API_KEY=your_gemini_api_key_here
GOOGLE_DISTANCE_MATRIX_API_KEY=your_maps_api_key_here
GEMINI_MODEL=gemini-2.5-flash-preview-04-17
```

---

## Requirements (`requirements.txt`)

```
google-genai>=1.0.0
httpx>=0.27.0
pydantic>=2.0.0
python-dotenv>=1.0.0
```

> ⚠️ **Do NOT install `google-generativeai`** — it is the old SDK and does not support Gemini 2.5 Flash. Use `google-genai` exclusively.

---

## Critical Implementation Notes

1. **JSON Mode:** Use `response_mime_type="application/json"` in `generate_json()` — Gemini 2.5 Flash will return raw JSON with **no markdown fences**. No stripping needed. Still wrap the `json.loads()` in a try/except as a safety net.
2. **Thinking Budget:** Gemini 2.5 Flash supports a `thinking_budget` parameter. For triage, set `thinking_budget=0` (fast, deterministic). You can increase it for complex dispatcher reasoning.
3. **Distance Matrix Rate Limiting:** Batch all volunteer coordinates into a **single Distance Matrix API call** (multiple origins, 1 destination) instead of individual calls to avoid quota exhaustion.
4. **Async:** All agent functions must use `async/await` — they will be called via `asyncio.create_task()` from FastAPI's background tasks. Note that `client.models.generate_content()` is synchronous — wrap it in `asyncio.to_thread()` to avoid blocking the event loop.
5. **Fallback:** If the Distance Matrix API fails, fall back to Haversine distance for ranking. Log this fallback in the `ai_reasoning_log`.
6. **Idempotency:** The `run_dispatch_pipeline` function should log the full triage + dispatch result to the `dispatch_logs` table (via a callback or direct DB call passed in).
7. **Model String:** Always check [Google AI Studio](https://aistudio.google.com) for the current preview model ID. The string `gemini-2.5-flash-preview-04-17` may update — use the `GEMINI_MODEL` env var so you can change it without a code deploy.
