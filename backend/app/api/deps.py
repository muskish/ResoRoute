from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from jose import JWTError
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID

from app.core.security import decode_token
from app.core.database import get_db
from app.models.volunteer import Volunteer

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login")

async def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db)
) -> Volunteer:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = decode_token(token)
        user_id: str = payload.get("sub")
        if user_id is None:
            raise credentials_exception
    except JWTError:
        raise credentials_exception

    # Fetch volunteer from DB
    volunteer = await db.get(Volunteer, UUID(user_id))
    if volunteer is None:
        raise credentials_exception
    
    # Attach role from token to the object for easy access
    volunteer.token_role = payload.get("role", "volunteer")
    
    return volunteer

def require_admin(current_user: Volunteer = Depends(get_current_user)):
    if current_user.token_role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="The user does not have enough privileges"
        )
    return current_user
