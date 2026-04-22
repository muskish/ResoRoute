import asyncio
import json
from schemas.triage import TriageResult
from agents.triage_agent import run_triage_agent
from agents.dispatcher_agent import run_dispatcher_agent
from orchestrator import run_dispatch_pipeline

async def test_triage_edge_cases():
    print("\n=== Testing Triage Edge Cases ===")
    
    # Edge Case 1: Ambiguous input
    print("\n1. Ambiguous Input ('help me please'):")
    res1 = await run_triage_agent("help me please")
    print(res1)
    
    # Edge Case 2: Massive unrelated text
    print("\n2. Nonsense Input ('I want a pizza with extra cheese'):")
    res2 = await run_triage_agent("I want a pizza with extra cheese")
    print(res2)


async def test_dispatcher_edge_cases():
    print("\n=== Testing Dispatcher Edge Cases ===")
    
    dummy_triage = TriageResult(
        priority="critical",
        required_skills=["medical"],
        incident_type="medical",
        estimated_people_affected=1
    )
    task_lat, task_lng = 19.1, 72.8
    
    # Edge Case 1: Zero volunteers
    print("\n1. Zero Volunteers:")
    res1 = await run_dispatcher_agent(dummy_triage, task_lat, task_lng, [])
    print(f"Assigned: {res1.assigned_volunteer_id} | Reasoning: {res1.ai_reasoning_log}")

    # Edge Case 2: Wrong skills only
    print("\n2. Volunteers available but wrong skills:")
    vols = [{"id": "v1", "skills": ["logistics"], "battery_level": 100}]
    res2 = await run_dispatcher_agent(dummy_triage, task_lat, task_lng, vols)
    print(f"Assigned: {res2.assigned_volunteer_id} | Reasoning: {res2.ai_reasoning_log}")
    
    # Edge Case 3: Dead battery
    print("\n3. Right skills but critical battery (<15%):")
    vols = [{"id": "v1", "skills": ["medical"], "battery_level": 14}]
    res3 = await run_dispatcher_agent(dummy_triage, task_lat, task_lng, vols)
    print(f"Assigned: {res3.assigned_volunteer_id} | Reasoning: {res3.ai_reasoning_log}")
    
    # Edge Case 4: No GPS data (Invalid GPS penalty)
    print("\n4. Right skills, high battery, but NO GPS coordinates:")
    vols = [{"id": "v1", "skills": ["medical"], "battery_level": 100}]
    res4 = await run_dispatcher_agent(dummy_triage, task_lat, task_lng, vols)
    print(f"Assigned: {res4.assigned_volunteer_id} | ETA: {res4.estimated_eta_seconds}s | Reasoning: {res4.ai_reasoning_log}")


if __name__ == "__main__":
    asyncio.run(test_triage_edge_cases())
    asyncio.run(test_dispatcher_edge_cases())
