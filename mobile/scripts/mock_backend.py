import asyncio
import json
import random
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import uvicorn

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

class LoginRequest(BaseModel):
    email: str
    password: str

@app.post("/api/v1/auth/login")
async def login(req: LoginRequest):
    return {"access_token": "mock_jwt_token", "volunteer_id": "vol-123"}

@app.post("/api/v1/auth/register")
async def register(req: dict):
    return {"access_token": "mock_jwt_token", "volunteer_id": "vol-123"}

@app.get("/api/v1/volunteers/{vol_id}")
async def get_volunteer(vol_id: str):
    return {"name": "Mock Volunteer", "email": "mock@test.com", "skills": ["CPR"]}

@app.patch("/api/v1/volunteers/{vol_id}/fcm-token")
async def update_fcm(vol_id: str, req: dict):
    print(f"[*] Received FCM Token for {vol_id}: {req.get('fcm_token')}")
    return {"status": "ok"}

@app.patch("/api/v1/tasks/{task_id}/status")
async def update_task_status(task_id: str, req: dict):
    print(f"[*] Task {task_id} updated to status: {req.get('status')}")
    return {"status": "ok"}

@app.patch("/api/v1/volunteers/{vol_id}")
async def update_volunteer(vol_id: str, req: dict):
    print(f"[*] Profile updated for {vol_id}: {req}")
    return {"status": "success", "message": "Profile updated successfully"}

@app.websocket("/api/v1/ws/volunteers/{vol_id}")
async def websocket_endpoint(websocket: WebSocket, vol_id: str):
    await websocket.accept()
    print(f"[*] WebSocket Connected: {vol_id}")
    
    # Send a mock task after 5 seconds to simulate incoming emergency
    async def simulate_dispatch():
        await asyncio.sleep(5)
        task = {
            "event": "dispatch_alert",
            "data": {
                "task_id": "task-mock-999",
                "task_title": "Multi-vehicle Collision",
                "priority": "critical",
                "lat": 19.1121,
                "lng": 72.8420,
                "emergency_contact": "+91-9876543210",
                "ai_reasoning": "High severity crash. Nearest EMT requested."
            }
        }
        try:
            await websocket.send_text(json.dumps(task))
            print(f"[*] Dispatched Mock Task to {vol_id}")
        except:
            pass

    asyncio.create_task(simulate_dispatch())

    try:
        while True:
            data = await websocket.receive_text()
            payload = json.loads(data)
            if payload.get("type") == "location_update":
                print(f"[GPS Ping] Vol: {vol_id} | Lat: {payload.get('lat')} Lng: {payload.get('lng')} Batt: {payload.get('battery')}%")
    except WebSocketDisconnect:
        print(f"[*] WebSocket Disconnected: {vol_id}")

if __name__ == "__main__":
    import os
    # Run server on port 8000
    os.system("echo \033[92n[ResoRoute Mock Backend] Running on http://10.0.2.2:8000\033[0m")
    uvicorn.run(app, host="0.0.0.0", port=8000)
