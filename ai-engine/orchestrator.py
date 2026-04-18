"""
ResoRoute AI Orchestrator
Entry point called by Ananya's FastAPI backend via ai_dispatch_service.py
"""
from agents.triage_agent import run_triage_agent
from agents.dispatcher_agent import run_dispatcher_agent


async def run_dispatch_pipeline(
    task_description: str,
    task_lat: float,
    task_lng: float,
    task_id: str,
    available_volunteers: list[dict],
) -> dict:
    """
    Full pipeline: Triage → Dispatch.

    Args:
        task_description: Raw unstructured emergency text
        task_lat / task_lng: Emergency location
        task_id: For logging purposes
        available_volunteers: List of volunteer dicts from the DB

    Returns:
        {
          "assigned_volunteer_id": str | None,
          "estimated_eta_seconds": int,
          "ai_reasoning_log": str,
          "triage_result": dict,
        }
    """
    print(f"[AI] Starting pipeline for task {task_id}")

    # Stage 1 — Triage
    triage = await run_triage_agent(task_description)
    print(f"[AI] Triage: priority={triage.priority}, skills={triage.required_skills}")

    # Stage 2 — Dispatch
    dispatch = await run_dispatcher_agent(
        triage_result=triage,
        task_lat=task_lat,
        task_lng=task_lng,
        available_volunteers=available_volunteers,
    )
    print(f"[AI] Dispatched to: {dispatch.assigned_volunteer_id}, ETA: {dispatch.estimated_eta_seconds}s")

    return {
        "assigned_volunteer_id": dispatch.assigned_volunteer_id,
        "estimated_eta_seconds": dispatch.estimated_eta_seconds,
        "ai_reasoning_log": dispatch.ai_reasoning_log,
        "triage_result": triage.model_dump(),
    }
