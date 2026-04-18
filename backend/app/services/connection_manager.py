from fastapi import WebSocket
import asyncio


class ConnectionManager:
    """
    Manages two sets of WebSocket connections:
    - per_volunteer: one WS per volunteer (mobile app)
    - dashboard: all connected web dashboards (broadcast channel)
    """

    def __init__(self):
        self.per_volunteer: dict[str, WebSocket] = {}   # volunteer_id → WebSocket
        self.dashboard: list[WebSocket] = []

    # ── Volunteer channel ──────────────────────────────────────
    async def connect_volunteer(self, volunteer_id: str, ws: WebSocket):
        await ws.accept()
        self.per_volunteer[volunteer_id] = ws

    def disconnect_volunteer(self, volunteer_id: str):
        self.per_volunteer.pop(volunteer_id, None)

    async def send_to_volunteer(self, volunteer_id: str, data: dict) -> bool:
        """Returns False if volunteer WS is not connected (use FCM fallback)."""
        ws = self.per_volunteer.get(volunteer_id)
        if ws:
            try:
                await ws.send_json(data)
                return True
            except Exception:
                self.disconnect_volunteer(volunteer_id)
        return False

    # ── Dashboard broadcast channel ────────────────────────────
    async def connect_dashboard(self, ws: WebSocket):
        await ws.accept()
        self.dashboard.append(ws)

    def disconnect_dashboard(self, ws: WebSocket):
        if ws in self.dashboard:
            self.dashboard.remove(ws)

    async def broadcast(self, data: dict):
        """Fan-out to all connected dashboard clients."""
        dead: list[WebSocket] = []
        for ws in self.dashboard:
            try:
                await ws.send_json(data)
            except Exception:
                dead.append(ws)
        for ws in dead:
            self.disconnect_dashboard(ws)


# Singleton — import this everywhere
manager = ConnectionManager()
