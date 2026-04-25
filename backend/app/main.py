from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import settings
from app.api.v1.endpoints import auth, tasks, volunteers
from app.api.v1.websockets import volunteer_ws, dashboard_ws
from app.services.fcm_service import init_firebase

app = FastAPI(title="ResoRoute API", version="1.0.0")

# Initialize Firebase for Push Notifications
init_firebase()

# ── CORS ──────────────────────────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── REST Routers ──────────────────────────────────────────────
app.include_router(auth.router,       prefix="/api/v1")
app.include_router(tasks.router,      prefix="/api/v1")
app.include_router(volunteers.router, prefix="/api/v1")

# ── WebSocket Routers ─────────────────────────────────────────
app.include_router(volunteer_ws.router, prefix="/api/v1")
app.include_router(dashboard_ws.router, prefix="/api/v1")


@app.get("/health")
async def health():
    return {"status": "ok", "service": "ResoRoute API"}
