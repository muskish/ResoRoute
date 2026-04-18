# ResoRoute 🚨

> **Google Solution Challenge — Smart Resource Allocation | Data-Driven Volunteer Coordination**

ResoRoute is a **multi-agent AI coordination platform** that acts as an autonomous emergency dispatcher. It ingests crisis pings, triages them with Gemini 2.5 Flash, and perfectly matches tasks to the nearest, best-equipped, and adequately charged volunteer on the ground — entirely bypassing human bottlenecks.

---

## The Problem

During natural disasters and social crises, volunteer deployment relies on fragmented, chaotic manual systems (spreadsheets, WhatsApp groups). This leads to:
- 🐢 **Slow response times** from manual coordination
- 🎯 **Mismatched skillsets** assigned to wrong tasks
- 🔥 **Volunteer burnout** from unbalanced workloads

## The Solution

ResoRoute deploys specialized AI agents that autonomously:
1. **Triage** incoming emergencies using LLMs
2. **Match** tasks to the optimal volunteer (skill + proximity + battery)
3. **Dispatch** in real-time via mobile notifications
4. **Display** live on a "God-view" web dashboard for organizers

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    ResoRoute Platform                    │
├──────────────┬──────────────┬────────────┬──────────────┤
│   /mobile    │  /ai-engine  │  /backend  │    /web      │
│   Flutter    │  Python +    │  FastAPI + │  Next.js +   │
│  Ground-Ops  │  Gemini Pro  │ PostgreSQL │   Tailwind   │
│  (Raunak)    │  (Raunak)    │  (Ananya)  │(Muskan+Chandak)│
└──────────────┴──────────────┴────────────┴──────────────┘
```

## Repository Structure

```
ResoRoute/
├── mobile/           # Flutter — Volunteer mobile terminal
│   └── instruction.md
├── ai-engine/        # Python — Triage + Dispatcher AI agents
│   └── instruction.md
├── backend/          # FastAPI — REST API + WebSocket server + DB
│   └── instruction.md
├── web/              # Next.js — NGO organizer dashboard
│   └── instruction.md
└── README.md
```

---

## Team & Ownership

| Module       | Lead(s)          | Tech                          |
|--------------|------------------|-------------------------------|
| `mobile/`    | Raunak           | Flutter, Hive, Google Maps    |
| `ai-engine/` | Raunak           | Python, Gemini 2.5 Flash      |
| `backend/`   | Ananya           | FastAPI, PostgreSQL, WebSocket|
| `web/`       | Muskan & Chandak | Next.js, Zustand, Google Maps |

---

## Design System

| Color Role        | Hex       |
|-------------------|-----------|
| Background        | `#0B0C10` |
| Surface           | `#1F2833` |
| Primary / Active  | `#00FF41` |
| Secondary / Info  | `#64FFDA` |
| Critical Alert    | `#FF2A2A` |
| En Route          | `#FFD700` |

---

## Getting Started

Each module has a detailed `instruction.md`. Start there:

- 📱 [Mobile Instructions](./mobile/instruction.md)
- 🤖 [AI Engine Instructions](./ai-engine/instruction.md)
- ⚙️ [Backend Instructions](./backend/instruction.md)
- 🖥️ [Web Instructions](./web/instruction.md)

---

## Data Flow

```
Crisis Event
    │
    ▼
POST /api/v1/tasks  (Ananya's backend)
    │
    ├─► [Background Task] run_dispatch_pipeline (Raunak's AI engine)
    │       │
    │       ├── Triage Agent (Gemini 1.5 Pro)
    │       └── Dispatcher Agent (Distance Matrix + Skill/Battery filter)
    │               │
    │               ▼
    │       WS → dispatch_alert → Volunteer's Flutter App (Raunak's mobile)
    │
    └─► WS → ai_dispatch_complete → Web Dashboard (Muskan & Chandak)
```
