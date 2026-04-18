# Central Nervous System (FastAPI / PostgreSQL)

**Lead:** Ananya
**Mission:** Architect the high-concurrency REST API, WebSocket server, and core database schema for the ResoRoute platform.

---

## Tech Stack

| Layer       | Technology                                        |
|-------------|---------------------------------------------------|
| Framework   | FastAPI (Python 3.11+)                            |
| Database    | PostgreSQL 15                                     |
| ORM         | SQLAlchemy 2.0 (async)                            |
| Migrations  | Alembic                                           |
| Auth        | JWT via `python-jose` + `passlib`                |
| WebSockets  | FastAPI native WebSocket support                  |
| Task Queue  | `asyncio.create_task` (lightweight) or Celery     |
| Deployment  | Docker + docker-compose                           |

---

## Database Schema (SQLAlchemy 2.0 — Async)

### Table 1: `volunteers`

```python
# models/volunteer.py
import uuid
from sqlalchemy import Column, String, Float, Integer, Enum, ARRAY, DateTime
from sqlalchemy.dialects.postgresql import UUID
import enum, datetime

class VolunteerStatus(str, enum.Enum):
    available = "available"
    en_route  = "en_route"
    busy      = "busy"
    offline   = "offline"

class Volunteer(Base):
    __tablename__ = "volunteers"

    id             = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name           = Column(String(100), nullable=False)
    phone          = Column(String(20), unique=True, nullable=False)
    email          = Column(String(150), unique=True, nullable=False)
    hashed_password= Column(String, nullable=False)
    skills         = Column(ARRAY(String), nullable=False, default=[])
    current_lat    = Column(Float, nullable=True)
    current_lng    = Column(Float, nullable=True)
    battery_level  = Column(Integer, nullable=True)  # 0-100
    status         = Column(Enum(VolunteerStatus), default=VolunteerStatus.offline, nullable=False)
    last_pinged_at = Column(DateTime(timezone=True), nullable=True)

    tasks          = relationship("Task", back_populates="assigned_volunteer")  # Required for FK relationship
```

### Table 2: `tasks`

```python
# models/task.py
import uuid, enum
from sqlalchemy import Column, String, Float, Enum, DateTime, ForeignKey, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

class TaskStatus(str, enum.Enum):
    pending     = "pending"
    dispatched  = "dispatched"
    in_progress = "in_progress"
    completed   = "completed"
    cancelled   = "cancelled"

class TaskPriority(str, enum.Enum):
    critical = "critical"
    high     = "high"
    medium   = "medium"
    low      = "low"

class Task(Base):
    __tablename__ = "tasks"

    id                   = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    title                = Column(String(200), nullable=False)
    description          = Column(String, nullable=False)
    priority             = Column(Enum(TaskPriority), nullable=False)
    req_skills           = Column(ARRAY(String), nullable=False, default=[])
    lat                  = Column(Float, nullable=False)
    lng                  = Column(Float, nullable=False)
    status               = Column(Enum(TaskStatus), default=TaskStatus.pending, nullable=False)
    assigned_volunteer_id= Column(UUID(as_uuid=True), ForeignKey("volunteers.id"), nullable=True)
    created_at           = Column(DateTime(timezone=True), server_default=func.now())

    assigned_volunteer   = relationship("Volunteer", back_populates="tasks")
```

### Table 3: `dispatch_logs`

```python
# models/dispatch_log.py
import uuid, enum
from sqlalchemy import Column, String, Enum, DateTime, ForeignKey, func
from sqlalchemy.dialects.postgresql import UUID

class ActionTaken(str, enum.Enum):
    ai_dispatched        = "ai_dispatched"
    manually_overridden  = "manually_overridden"
    volunteer_declined   = "volunteer_declined"
    system_reassigned    = "system_reassigned"

class DispatchLog(Base):
    __tablename__ = "dispatch_logs"

    id               = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    task_id          = Column(UUID(as_uuid=True), ForeignKey("tasks.id"), nullable=False)
    volunteer_id     = Column(UUID(as_uuid=True), ForeignKey("volunteers.id"), nullable=False)
    ai_reasoning_log = Column(String, nullable=True)
    action_taken     = Column(Enum(ActionTaken), nullable=False)
    timestamp        = Column(DateTime(timezone=True), server_default=func.now())
```

---

## REST API Endpoints

### Auth

#### `POST /api/v1/auth/register`
- **Description:** Registers a new volunteer account. Only callable by an admin or an open endpoint during onboarding.
- **Request Body:**
  ```json
  {
    "name": "Priya Sharma",
    "email": "priya@ngo.org",
    "phone": "+919876543210",
    "password": "securepass",
    "skills": ["medical", "rescue"]
  }
  ```
- **Response `201`:**
  ```json
  { "volunteer_id": "UUID", "message": "Account created. Awaiting admin approval." }
  ```

#### `POST /api/v1/auth/login`
- **Description:** Authenticates a volunteer or admin. Returns a short-lived JWT.
- **Request Body:**
  ```json
  { "email": "volunteer@email.com", "password": "secret" }
  ```
- **Response `200`:**
  ```json
  { "access_token": "eyJ...", "token_type": "bearer", "role": "volunteer" }
  ```
- **Response `401`:** Invalid credentials.

---

### Tasks

#### `POST /api/v1/tasks`
- **Description:** Creates a new emergency task.
- **Auth:** Admin JWT required.
- **⚡ CRITICAL:** After saving the task to the DB, **immediately trigger Raunak's `run_dispatch_pipeline()` as an `asyncio.create_task()`** (non-blocking). Do not wait for AI to complete before returning `201`.
- **Request Body:**
  ```json
  {
    "title": "Kurla Building Collapse",
    "description": "3 people trapped. One bleeding. Immediate rescue needed.",
    "lat": 19.0760,
    "lng": 72.8777
  }
  ```
- **Response `201`:**
  ```json
  {
    "task_id": "UUID",
    "status": "pending",
    "message": "Task created. AI dispatcher is finding the optimal volunteer."
  }
  ```

#### `GET /api/v1/tasks`
- **Description:** Returns all active (non-completed, non-cancelled) tasks. Used by the web dashboard map.
- **Auth:** Any valid JWT.
- **Response `200`:** Array of Task objects with `assigned_volunteer` nested.

#### `PATCH /api/v1/tasks/{task_id}/status`
- **Description:** Called by the **mobile app** to update task progress.
- **Auth:** Volunteer JWT. Must verify the volunteer is the `assigned_volunteer_id` for this task.
- **Request Body:**
  ```json
  { "status": "in_progress" }
  ```
  Valid values: `in_progress` | `completed`
- **Response `200`:** Updated Task object.
- **Side Effect:** Broadcast the change to `ws://api/v1/ws/dashboard`.

#### `POST /api/v1/tasks/{task_id}/override`
- **Description:** Web admin manually reassigns a task to a different volunteer.
- **Auth:** Admin JWT required.
- **Request Body:**
  ```json
  { "new_volunteer_id": "UUID", "reason": "Closest unit was offline" }
  ```
- **Response `200`:** Updated Task with new assignment.
- **Side Effect:** 
  1. Write a `DispatchLog` with `action_taken = "manually_overridden"`.
  2. Push a `dispatch_alert` via WebSocket to the new volunteer.
  3. Broadcast update to the dashboard WebSocket.

---

### Volunteers

#### `GET /api/v1/volunteers`
- **Description:** Returns all volunteers and their last known location/status. Used by web map and AI Dispatcher.
- **Auth:** Any valid JWT.
- **Response `200`:** Array of Volunteer objects (exclude `hashed_password`).

#### `GET /api/v1/volunteers/{volunteer_id}`
- **Description:** Returns a single volunteer's profile. Used by the mobile app on login to hydrate local state.
- **Auth:** Volunteer JWT (can only fetch their own record) or Admin JWT (can fetch any).
- **Response `200`:** Single Volunteer object.
- **Response `404`:** Volunteer not found.

#### `PATCH /api/v1/volunteers/{volunteer_id}/fcm-token`
- **Description:** Mobile app registers its Firebase Cloud Messaging (FCM) token after login. Needed to send push notifications when the app is **force-killed** and the WebSocket connection is dead.
- **Auth:** Volunteer JWT.
- **Request Body:**
  ```json
  { "fcm_token": "firebase_device_token_string" }
  ```
- **Response `200`:** `{ "message": "FCM token updated" }`
- **Schema Note:** Add a `fcm_token` column (`String`, nullable) to the `volunteers` table.

---

## WebSocket Endpoints

### `ws://api/v1/ws/volunteers/{volunteer_id}`

**Purpose:** Bidirectional channel between backend and each mobile app.

**Inbound (from mobile app):**
```json
{
  "event": "location_update",
  "data": {
    "volunteer_id": "UUID",
    "current_lat": 19.0760,
    "current_lng": 72.8777,
    "battery_level": 85,
    "status": "available"
  }
}
```
**Action:** Update `volunteers` table. Broadcast the location update to `ws/dashboard`.

**Outbound (to mobile app, push when AI dispatches):**
```json
{
  "event": "dispatch_alert",
  "data": {
    "task_id": "UUID",
    "task_title": "Kurla Building Collapse",
    "priority": "critical",
    "lat": 19.0760,
    "lng": 72.8777,
    "emergency_contact": "+91-9876543210",
    "ai_reasoning": "Selected based on 3m ETA and matching skills."
  }
}
```

---

### `ws://api/v1/ws/dashboard`

**Purpose:** Broadcast-only channel for the web dashboard. All connected dashboard clients receive every event.

**Broadcasts:**
```json
{
  "event": "volunteer_moved",
  "data": { "volunteer_id": "UUID", "lat": 19.01, "lng": 72.87, "status": "en_route" }
}
```
```json
{
  "event": "task_status_changed",
  "data": { "task_id": "UUID", "status": "in_progress", "assigned_volunteer_id": "UUID" }
}
```
```json
{
  "event": "ai_dispatch_complete",
  "data": {
    "task_id": "UUID",
    "volunteer_id": "UUID",
    "ai_reasoning_log": "Full reasoning string...",
    "eta_seconds": 187
  }
}
```

**Implementation Note:** Use a `ConnectionManager` class with a `List[WebSocket]` for all dashboard clients. Iterate + `await websocket.send_json(data)` to fan-out broadcast.

---

## Project Directory Structure

```
backend/
├── app/
│   ├── api/
│   │   └── v1/
│   │       ├── endpoints/
│   │       │   ├── auth.py
│   │       │   ├── tasks.py
│   │       │   └── volunteers.py
│   │       └── websockets/
│   │           ├── volunteer_ws.py
│   │           └── dashboard_ws.py
│   ├── core/
│   │   ├── config.py          # Pydantic Settings (env vars)
│   │   ├── security.py        # JWT creation/verification
│   │   └── database.py        # Async SQLAlchemy engine
│   ├── models/
│   │   ├── volunteer.py
│   │   ├── task.py
│   │   └── dispatch_log.py
│   ├── schemas/               # Pydantic request/response schemas
│   │   ├── volunteer.py
│   │   ├── task.py
│   │   └── auth.py
│   ├── services/
│   │   ├── ai_dispatch_service.py   # Calls Raunak's ai-engine orchestrator
│   │   └── connection_manager.py    # WebSocket fan-out manager
│   └── main.py
├── alembic/
├── alembic.ini
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
├── .env.example
└── instruction.md
```

---

## Environment Variables (`.env.example`)

```env
DATABASE_URL=postgresql+asyncpg://user:password@localhost:5432/resoroute
SECRET_KEY=your-super-secret-jwt-key
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=1440
AI_ENGINE_PATH=../ai-engine  # or a microservice URL if deployed separately
```

---

## Requirements (`requirements.txt`)

```
fastapi>=0.111.0
uvicorn[standard]>=0.29.0
sqlalchemy[asyncio]>=2.0.0
asyncpg>=0.29.0
alembic>=1.13.0
pydantic[email]>=2.0.0
pydantic-settings>=2.0.0
python-jose[cryptography]>=3.3.0
passlib[bcrypt]>=1.7.4
python-multipart>=0.0.9
httpx>=0.27.0
```

---

## Critical Implementation Notes

1. **Async Throughout:** Use `AsyncSession` from SQLAlchemy 2.0. Never use blocking ORM calls in an async route.
2. **WebSocket Fan-out:** The `ConnectionManager` in `/services/connection_manager.py` must handle disconnections gracefully — remove a WebSocket from the list if `send_json` raises a `WebSocketDisconnect`.
3. **AI Dispatch Trigger:** In `POST /api/v1/tasks`, use `background_tasks.add_task(run_dispatch_pipeline, ...)` (FastAPI `BackgroundTasks`) — this is non-blocking and doesn't require Celery for MVP.
4. **Alembic Migrations:** All schema changes must go through Alembic. Never use `Base.metadata.create_all()` in production.
5. **CORS:** Configure CORS in `main.py` to allow the Next.js frontend origin and the Flutter app's requests:
   ```python
   from fastapi.middleware.cors import CORSMiddleware
   app.add_middleware(
       CORSMiddleware,
       allow_origins=["http://localhost:3000", "https://your-deployed-domain.com"],
       allow_credentials=True,
       allow_methods=["*"],
       allow_headers=["*"],
   )
   ```
6. **Rate Limiting:** Add `slowapi` to protect the `POST /api/v1/tasks` endpoint from abuse (max 10 requests/minute per IP).
7. **FCM Fallback:** When the AI dispatches a volunteer, first try the WebSocket. If the volunteer's WS connection is not in the active connections dict, fall back to sending an FCM push notification using the stored `fcm_token` via the Firebase Admin SDK (`firebase-admin` pip package). Add `firebase-admin>=6.0.0` to `requirements.txt`.
8. **Password Hashing:** Never store plain-text passwords. Always use `passlib.context.CryptContext(schemes=["bcrypt"])` to hash on register and verify on login.
