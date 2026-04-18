from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from app.services.connection_manager import manager

router = APIRouter(tags=["websocket"])


@router.websocket("/ws/dashboard")
async def dashboard_ws(ws: WebSocket):
    await manager.connect_dashboard(ws)
    try:
        while True:
            # Dashboard is receive-only from clients — but keep connection alive
            await ws.receive_text()
    except WebSocketDisconnect:
        manager.disconnect_dashboard(ws)
