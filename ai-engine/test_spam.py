import asyncio
import json
from schemas.triage import TriageResult
from agents.dispatcher_agent import run_dispatcher_agent

async def test_non_emergency_guard():
    print("\n=== Testing Non-Emergency Guard ===")
    
    spam_triage = TriageResult(
        priority="low",
        required_skills=[],
        incident_type="other",
        estimated_people_affected=None
    )
    task_lat, task_lng = 19.1, 72.8
    
    vols = [{"id": "v1", "skills": ["medical", "rescue"], "battery_level": 100}]
    
    res = await run_dispatcher_agent(spam_triage, task_lat, task_lng, vols)
    print(f"Assigned: {res.assigned_volunteer_id} | Reasoning: {res.ai_reasoning_log}")

if __name__ == "__main__":
    asyncio.run(test_non_emergency_guard())
