from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.core.database import get_db
from app.core.security import hash_password, verify_password, create_access_token
from app.models.volunteer import Volunteer
from app.schemas.auth import RegisterRequest, LoginRequest, TokenResponse

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(body: RegisterRequest, db: AsyncSession = Depends(get_db)):
    # Check duplicate email / phone
    existing = await db.execute(select(Volunteer).where(Volunteer.email == body.email))
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="Email already registered")

    volunteer = Volunteer(
        name=body.name,
        email=body.email,
        phone=body.phone,
        hashed_password=hash_password(body.password),
        skills=body.skills,
    )
    db.add(volunteer)
    await db.commit()
    await db.refresh(volunteer)
    token = create_access_token(subject=str(volunteer.id))
    return TokenResponse(access_token=token, role="volunteer", volunteer_id=str(volunteer.id))


@router.post("/login", response_model=TokenResponse)
async def login(body: LoginRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(Volunteer).where(Volunteer.email == body.email))
    volunteer = result.scalar_one_or_none()

    if not volunteer or not verify_password(body.password, volunteer.hashed_password):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials")

    token = create_access_token(subject=str(volunteer.id))
    return TokenResponse(access_token=token, role="volunteer", volunteer_id=str(volunteer.id))
