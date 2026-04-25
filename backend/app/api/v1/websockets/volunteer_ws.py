from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime, timezone

from jose import JWTError
from app.core.database import AsyncSessionLocal
from app.models.volunteer import Volunteer, VolunteerStatus
from app.services.connection_manager import manager
from app.core.security import decode_token

router = APIRouter(tags=["websocket"])


@router.websocket("/ws/volunteers/{volunteer_id}")
async def volunteer_ws(volunteer_id: str, ws: WebSocket):
    # ── Auth Check ─────────────────────────────────────────────
    token = ws.query_params.get("token")
    if not token:
        await ws.accept()  # Must accept before closing with custom code in some versions of FastAPI
        await ws.close(code=4003, reason="Missing authentication token")
        return

    try:
        payload = decode_token(token)
        # Verify the token belongs to the volunteer ID in the URL
        if payload.get("sub") != volunteer_id:
            await ws.accept()
            await ws.close(code=4003, reason="Token mismatch")
            return
    except JWTError:
        await ws.accept()
        await ws.close(code=4003, reason="Invalid or expired token")
        return
    except Exception:
        await ws.accept()
        await ws.close(code=4000, reason="Authentication failed")
        return

    await manager.connect_volunteer(volunteer_id, ws)
    try:
        while True:
            data = await ws.receive_json()

            if data.get("event") == "location_update":
                loc = data["data"]

                # Update volunteer record in PostgreSQL
                async with AsyncSessionLocal() as db:
                    from uuid import UUID
                    volunteer = await db.get(Volunteer, UUID(volunteer_id))
                    if volunteer:
                        volunteer.current_lat = loc.get("current_lat")
                        volunteer.current_lng = loc.get("current_lng")
                        volunteer.battery_level = loc.get("battery_level")
                        volunteer.status = loc.get("status", VolunteerStatus.available)
                        volunteer.last_pinged_at = datetime.now(timezone.utc)
                        await db.commit()

                # Broadcast movement to dashboard
                await manager.broadcast({
                    "event": "volunteer_moved",
                    "data": {
                        "volunteer_id": volunteer_id,
                        "lat": loc.get("current_lat"),
                        "lng": loc.get("current_lng"),
                        "battery_level": loc.get("battery_level"),
                        "status": loc.get("status"),
                    }
                })

    except WebSocketDisconnect:
        manager.disconnect_volunteer(volunteer_id)
        # Mark volunteer offline
        async with AsyncSessionLocal() as db:
            from uuid import UUID
            volunteer = await db.get(Volunteer, UUID(volunteer_id))
            if volunteer:
                volunteer.status = VolunteerStatus.offline
                await db.commit()
