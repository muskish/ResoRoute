from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks, status, Request
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from app.core.database import get_db
from app.models.task import Task, TaskStatus
from app.models.dispatch_log import DispatchLog, ActionTaken
from app.schemas.task import TaskCreate, TaskOut, TaskStatusUpdate, TaskOverride
from app.services.ai_dispatch_service import dispatch_task
from app.services.connection_manager import manager
from app.api.deps import get_current_user, require_admin
from app.models.volunteer import Volunteer
from app.core.rate_limiter import limiter

router = APIRouter(prefix="/tasks", tags=["tasks"])


@router.post("", status_code=status.HTTP_201_CREATED)
@limiter.limit("10/minute")
async def create_task(
    request: Request,
    body: TaskCreate,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
    reporter: Volunteer = Depends(get_current_user),   # volunteers + admins can report
):
    task = Task(
        title=body.title,
        description=body.description,
        lat=body.lat,
        lng=body.lng,
        reported_by=reporter.name,
        reporter_id=reporter.id,   # used to exclude reporter from being dispatched to their own incident
    )
    db.add(task)
    await db.commit()
    await db.refresh(task)

    # Fire AI dispatcher asynchronously — opens its own DB session
    background_tasks.add_task(dispatch_task, str(task.id))

    return {"task_id": str(task.id), "status": "pending", "message": "AI dispatcher activated."}


@router.get("", response_model=list[TaskOut])
async def get_tasks(
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    result = await db.execute(
        select(Task).where(Task.status.not_in([TaskStatus.completed, TaskStatus.cancelled]))
    )
    return result.scalars().all()


@router.get("/{task_id}", response_model=TaskOut)
async def get_task(
    task_id: UUID,
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    task = await db.get(Task, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")
    return task


@router.patch("/{task_id}/status", response_model=TaskOut)
async def update_task_status(
    task_id: UUID,
    body: TaskStatusUpdate,
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    task = await db.get(Task, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")

    # Access Check: Admins can update any task, volunteers only their own.
    if user.token_role != "admin" and task.assigned_volunteer_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized to update this task")

    task.status = body.status
    await db.commit()
    await db.refresh(task)

    await manager.broadcast({"event": "task_status_changed", "data": {
        "task_id": str(task_id), "status": body.status, "assigned_volunteer_id": str(task.assigned_volunteer_id)
    }})
    return task


@router.post("/{task_id}/override")
async def override_task(
    task_id: UUID,
    body: TaskOverride,
    db: AsyncSession = Depends(get_db),
    admin: Volunteer = Depends(require_admin),
):
    task = await db.get(Task, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")

    task.assigned_volunteer_id = body.new_volunteer_id
    task.status = TaskStatus.dispatched

    log = DispatchLog(
        task_id=task_id,
        volunteer_id=body.new_volunteer_id,
        ai_reasoning_log=f"Manual override by admin. Reason: {body.reason}",
        action_taken=ActionTaken.manually_overridden,
    )
    db.add(log)
    await db.commit()

    # Push alert to reassigned volunteer
    ws_sent = await manager.send_to_volunteer(str(body.new_volunteer_id), {
        "event": "dispatch_alert",
        "data": {"task_id": str(task_id), "task_title": task.title, "lat": task.lat, "lng": task.lng}
    })
    
    if not ws_sent:
        # FCM Fallback for manual override
        target_volunteer = await db.get(Volunteer, body.new_volunteer_id)
        if target_volunteer and target_volunteer.fcm_token:
            from app.services.fcm_service import send_fcm_notification
            send_fcm_notification(
                token=target_volunteer.fcm_token,
                title="🚨 MANUAL REASSIGNMENT",
                body=f"Urgent: Coordinator reassigned task '{task.title}' to you.",
                data={
                    "task_id": str(task_id),
                    "task_title": task.title,
                    "lat": str(task.lat),
                    "lng": str(task.lng),
                }
            )
    # Broadcast to dashboard
    await manager.broadcast({"event": "task_status_changed", "data": {
        "task_id": str(task_id), "status": "dispatched",
        "assigned_volunteer_id": str(body.new_volunteer_id)
    }})
    return {"message": "Task reassigned successfully"}
