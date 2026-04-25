from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from app.core.database import get_db
from app.models.volunteer import Volunteer
from app.schemas.volunteer import VolunteerOut, FCMTokenUpdate, VolunteerUpdate
from app.api.deps import get_current_user

router = APIRouter(prefix="/volunteers", tags=["volunteers"])


@router.get("", response_model=list[VolunteerOut])
async def get_all_volunteers(
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    result = await db.execute(select(Volunteer))
    return result.scalars().all()


@router.get("/{volunteer_id}", response_model=VolunteerOut)
async def get_volunteer(
    volunteer_id: UUID,
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    if user.token_role != "admin" and user.id != volunteer_id:
        raise HTTPException(status_code=403, detail="Not authorized to access this profile")
    volunteer = await db.get(Volunteer, volunteer_id)
    if not volunteer:
        raise HTTPException(status_code=404, detail="Volunteer not found")
    return volunteer


@router.patch("/{volunteer_id}", response_model=VolunteerOut)
async def update_volunteer(
    volunteer_id: UUID,
    body: VolunteerUpdate,
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    if user.token_role != "admin" and user.id != volunteer_id:
        raise HTTPException(status_code=403, detail="Not authorized to update this profile")
    volunteer = await db.get(Volunteer, volunteer_id)
    if not volunteer:
        raise HTTPException(status_code=404, detail="Volunteer not found")
    if body.name is not None:
        volunteer.name = body.name
    if body.phone is not None:
        volunteer.phone = body.phone
    if body.skills is not None:
        volunteer.skills = body.skills
    await db.commit()
    await db.refresh(volunteer)
    return volunteer


@router.patch("/{volunteer_id}/fcm-token")
async def update_fcm_token(
    volunteer_id: UUID,
    body: FCMTokenUpdate,
    db: AsyncSession = Depends(get_db),
    user: Volunteer = Depends(get_current_user),
):
    if user.id != volunteer_id:
        raise HTTPException(status_code=403, detail="Cannot update FCM token for another user")
    volunteer = await db.get(Volunteer, volunteer_id)
    if not volunteer:
        raise HTTPException(status_code=404, detail="Volunteer not found")
    volunteer.fcm_token = body.fcm_token
    await db.commit()
    return {"message": "FCM token updated"}
