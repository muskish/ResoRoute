"""
Calls Raunak's ai-engine orchestrator.
Runs as a FastAPI BackgroundTask after POST /api/v1/tasks.
"""
import sys
import os
import asyncio

# Allow importing the ai-engine package if running as a monorepo
AI_ENGINE_PATH = os.getenv("AI_ENGINE_PATH", "../ai-engine")
if AI_ENGINE_PATH not in sys.path:
    sys.path.insert(0, AI_ENGINE_PATH)

from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from app.models.volunteer import Volunteer, VolunteerStatus
from app.models.task import Task, TaskStatus
from app.models.dispatch_log import DispatchLog, ActionTaken
from app.services.connection_manager import manager

try:
    from orchestrator import run_dispatch_pipeline
    AI_AVAILABLE = True
except ImportError:
    AI_AVAILABLE = False
    print("[ai_dispatch] WARNING: ai-engine not found - dispatch will be skipped. Set AI_ENGINE_PATH in .env.")


async def dispatch_task(task_id: str):
    """
    Called as a background task after a new Task is created.
    Opens its own DB session (the request session closes when the response is sent).
    1. Fetches available volunteers from PostgreSQL
    2. Calls AI orchestrator
    3. Updates Task + creates DispatchLog
    4. Pushes alerts via WebSocket (or FCM fallback)
    """
    if not AI_AVAILABLE:
        return

    from app.core.database import AsyncSessionLocal
    async with AsyncSessionLocal() as db:
        await _run_dispatch(task_id, db)


async def _run_dispatch(task_id: str, db: AsyncSession):
    # 1. Fetch the task
    task = await db.get(Task, UUID(task_id))
    if not task:
        return

    # 2. Fetch available volunteers
    result = await db.execute(
        select(Volunteer).where(Volunteer.status == VolunteerStatus.available)
    )
    volunteers = result.scalars().all()

    if not volunteers:
        print(f"No available volunteers for task {task_id}")
        return

    volunteer_dicts = [
        {
            "id": str(v.id),
            "name": v.name,
            "skills": v.skills or [],
            "current_lat": v.current_lat,
            "current_lng": v.current_lng,
            "battery_level": v.battery_level or 0,
            "status": v.status,
        }
        for v in volunteers
    ]

    # 3. Run AI pipeline
    result_data = await run_dispatch_pipeline(
        task_description=task.description,
        task_lat=task.lat,
        task_lng=task.lng,
        task_id=task_id,
        available_volunteers=volunteer_dicts,
    )

    assigned_id = result_data.get("assigned_volunteer_id")
    eta = result_data.get("estimated_eta_seconds", 0)
    reasoning = result_data.get("ai_reasoning_log", "")
    triage = result_data.get("triage_result", {})

    if not assigned_id:
        return

    # 4. Update Task in PostgreSQL
    task.status = TaskStatus.dispatched
    task.assigned_volunteer_id = UUID(assigned_id)
    # Cast string to enum to avoid type mismatch
    priority_str = triage.get("priority", "medium")
    from app.models.task import TaskPriority
    task.priority = TaskPriority(priority_str) if priority_str in TaskPriority._value2member_map_ else None
    task.req_skills = triage.get("required_skills", [])

    # 5. Write DispatchLog
    log = DispatchLog(
        task_id=task.id,
        volunteer_id=UUID(assigned_id),
        ai_reasoning_log=reasoning,
        action_taken=ActionTaken.ai_dispatched,
    )
    db.add(log)
    await db.commit()

    # 6. Push dispatch_alert to volunteer via WebSocket
    alert_payload = {
        "event": "dispatch_alert",
        "data": {
            "task_id": task_id,
            "task_title": task.title,
            "priority": task.priority,
            "lat": task.lat,
            "lng": task.lng,
            "emergency_contact": "",   # populate from task metadata if available
            "ai_reasoning": reasoning,
        }
    }
    ws_sent = await manager.send_to_volunteer(assigned_id, alert_payload)

    if not ws_sent:
        # ── FCM Fallback ───────────────────────────────────────
        # If WebSocket fails, send a Push Notification
        volunteer = await db.get(Volunteer, UUID(assigned_id))
        if volunteer and volunteer.fcm_token:
            from app.services.fcm_service import send_fcm_notification
            send_fcm_notification(
                token=volunteer.fcm_token,
                title="🚨 EMERGENCY DISPATCH",
                body=f"New Task: {task.title}. Tap for details.",
                data={
                    "task_id": str(task.id),
                    "task_title": str(task.title),
                    "priority": str(task.priority.value if task.priority else "medium"),
                    "lat": str(task.lat),
                    "lng": str(task.lng),
                    "ai_reasoning": str(reasoning),
                }
            )
        else:
            print(f"[ai_dispatch] Volunteer {assigned_id} not on WS and no FCM token found.")

    # 7. Broadcast to dashboard
    await manager.broadcast({
        "event": "ai_dispatch_complete",
        "data": {
            "task_id": task_id,
            "volunteer_id": assigned_id,
            "ai_reasoning_log": reasoning,
            "eta_seconds": eta,
        }
    })
