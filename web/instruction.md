# Web Command Center (Next.js)

**Leads:** Muskan (UI/UX & State) & Chandak (Cartography & Live Data)
**Mission:** Build the "God-view" real-time dashboard for NGO organizers overseeing the crisis.

---

## Shared Setup (Both Leads)

### Initialize the Project

```bash
cd web/
npx create-next-app@latest . --typescript --tailwind --app --eslint --import-alias "@/*"
npm install zustand @types/googlemaps
```

### Tailwind Color Config (`tailwind.config.ts`)

```ts
import type { Config } from 'tailwindcss'

const config: Config = {
  content: ['./app/**/*.{ts,tsx}', './components/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        background: '#0B0C10',
        surface:    '#1F2833',
        primary:    '#00FF41',   // Green — Available
        secondary:  '#64FFDA',   // Cyan — Low priority / Info
        critical:   '#FF2A2A',   // Red — Critical alert
        warning:    '#FFD700',   // Yellow — En route
      },
      fontFamily: {
        sans: ['Inter', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
    },
  },
  plugins: [],
}
export default config
```

---

## Muskan's Responsibilities — UI/UX & Global State

### 1. Global State (Zustand)

Create a single store that Chandak's map component feeds into via the WebSocket:

```ts
// store/useResoRouteStore.ts
import { create } from 'zustand'

export interface Volunteer {
  id: string
  name: string
  lat: number
  lng: number
  status: 'available' | 'en_route' | 'busy' | 'offline'
  battery_level: number
  skills: string[]
}

export interface Task {
  id: string
  title: string
  priority: 'critical' | 'high' | 'medium' | 'low'
  lat: number
  lng: number
  status: 'pending' | 'dispatched' | 'in_progress' | 'completed'
  assigned_volunteer_id: string | null
}

export interface AILogEntry {
  id: string
  timestamp: string
  message: string
  task_id: string
  volunteer_id: string
}

interface ResoRouteStore {
  volunteers: Volunteer[]
  tasks: Task[]
  aiLogs: AILogEntry[]
  setVolunteers:    (volunteers: Volunteer[]) => void        // called once on page load via REST
  setTasks:         (tasks: Task[]) => void                  // called once on page load via REST
  updateVolunteer:  (data: Partial<Volunteer> & { id: string }) => void
  updateTask:       (data: Partial<Task> & { id: string }) => void
  addAILog:         (log: AILogEntry) => void
}

export const useResoRouteStore = create<ResoRouteStore>((set) => ({
  volunteers: [],
  tasks: [],
  aiLogs: [],
  setVolunteers: (volunteers) => set({ volunteers }),
  setTasks: (tasks) => set({ tasks }),
  updateVolunteer: (data) =>
    set((state) => ({
      volunteers: state.volunteers.map((v) => v.id === data.id ? { ...v, ...data } : v),
    })),
  updateTask: (data) =>
    set((state) => ({
      tasks: state.tasks.map((t) => t.id === data.id ? { ...t, ...data } : t),
    })),
  addAILog: (log) =>
    set((state) => ({ aiLogs: [log, ...state.aiLogs].slice(0, 100) })), // Keep last 100
}))
```

---

### 2. Agent Activity Feed Sidebar

**Component:** `components/AgentActivityFeed.tsx`

- A fixed right sidebar, `w-80`, scrollable vertically.
- Displays the `aiLogs` array from Zustand in real-time.
- Each entry should animate in (slide from right, fade in).
- Use `useResoRouteStore(state => state.aiLogs)` to subscribe.

**Design spec:**
```tsx
// Each log card:
<div className="rounded-lg bg-surface bg-opacity-70 backdrop-blur-md border border-primary/20 p-3 mb-2">
  <p className="text-primary text-xs font-mono">{log.timestamp}</p>
  <p className="text-white text-sm mt-1">{log.message}</p>
</div>
```

**Example log message:**
> `ResoRoute AI → Assigned V-102 (Priya Sharma) to "Kurla Collapse" — 3m 7s ETA, 78% battery, skills matched [medical, rescue]`

---

### 3. Glassmorphism UI Rules

Apply to all modals, sidebars, and pop-ups floating over the map:

```css
/* Glassmorphism utility (add to globals.css) */
.glass-panel {
  background: rgba(31, 40, 51, 0.70);   /* #1F2833 @ 70% */
  backdrop-filter: blur(12px);
  -webkit-backdrop-filter: blur(12px);
  border: 1px solid rgba(0, 255, 65, 0.15);
  border-radius: 12px;
}
```

Or in Tailwind:
```
className="bg-surface/70 backdrop-blur-md border border-primary/20 rounded-xl"
```

---

### 3. Initial Data Hydration

On first load, **before** the WebSocket opens, fetch existing data from the REST API to populate the map:

```tsx
// components/WebSocketInit.tsx  — also handles initial REST fetch
'use client'
import { useEffect } from 'react'
import { useResoRouteStore } from '@/store/useResoRouteStore'
import { useDashboardWebSocket } from '@/hooks/useDashboardWebSocket'

export function WebSocketInit() {
  const { setVolunteers, setTasks } = useResoRouteStore()

  useEffect(() => {
    // Hydrate store from REST on first load
    const load = async () => {
      const [vRes, tRes] = await Promise.all([
        fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/v1/volunteers`, {
          headers: { Authorization: `Bearer ${localStorage.getItem('token')}` }
        }),
        fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/v1/tasks`, {
          headers: { Authorization: `Bearer ${localStorage.getItem('token')}` }
        }),
      ])
      setVolunteers(await vRes.json())
      setTasks(await tRes.json())
    }
    load()
  }, [])

  useDashboardWebSocket()  // WebSocket updates will patch the store from here on
  return null
}
```

---

### 4. TopBar Component

**Component:** `components/TaskDetailModal.tsx`

**Component:** `components/TopBar.tsx`

A thin floating header bar at the top of the screen. Must display:
- **Left:** ResoRoute logo + wordmark
- **Center:** Live stats row — `Active Tasks: N` | `Volunteers On-Ground: N` | `Critical: N` (all from Zustand)
- **Right:** Connection status indicator (green dot = WS connected, red = disconnected)

**Design spec:**
```tsx
// Thin glassmorphism bar
<header className="absolute top-4 left-1/2 -translate-x-1/2 z-20 flex items-center gap-6
                  px-6 py-2 rounded-2xl bg-surface/70 backdrop-blur-md
                  border border-primary/20 pointer-events-auto">
  <span className="font-mono text-primary font-bold tracking-widest">RESO<span className="text-secondary">ROUTE</span></span>
  <StatChip label="Active Tasks" value={tasks.filter(t => t.status !== 'completed').length} />
  <StatChip label="On-Ground" value={volunteers.filter(v => v.status !== 'offline').length} />
  <WSStatusDot connected={isConnected} />
</header>
```

---

### 5. Task Detail Modal
- Task title + priority badge
- Assigned volunteer name + ETA
- Full `ai_reasoning_log`
- **Override button** → triggers Chandak's drag-and-drop / override flow

---

### 5. Priority Badge Component

```tsx
// components/PriorityBadge.tsx
const colors = {
  critical: 'bg-critical/20 text-critical border-critical',
  high:     'bg-orange-500/20 text-orange-400 border-orange-500',
  medium:   'bg-warning/20 text-yellow-400 border-warning',
  low:      'bg-secondary/20 text-secondary border-secondary',
}

export function PriorityBadge({ priority }: { priority: string }) {
  return (
    <span className={`px-2 py-0.5 rounded text-xs font-mono border ${colors[priority]}`}>
      {priority.toUpperCase()}
    </span>
  )
}
```

---

## Chandak's Responsibilities — Cartography & Live Data

### 1. Full-Screen Map Setup

**Component:** `components/LiveMap.tsx`

- The Google Map must render at **`100vw` × `100vh`**, as the absolute base layer.
- All UI (sidebar, header, modals) floats **above** the map using `z-index`.
- Use the `@googlemaps/js-api-loader` package for cleaner initialization.

```bash
npm install @googlemaps/js-api-loader
```

```tsx
// components/LiveMap.tsx  (simplified skeleton)
'use client'
import { useEffect, useRef } from 'react'
import { Loader } from '@googlemaps/js-api-loader'

export function LiveMap() {
  const mapRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const loader = new Loader({
      apiKey: process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY!,
      version: 'weekly',
    })
    loader.load().then(() => {
      new google.maps.Map(mapRef.current!, {
        center: { lat: 19.0760, lng: 72.8777 }, // Mumbai default
        zoom: 13,
        styles: DARK_MAP_STYLE, // See dark map JSON below
        disableDefaultUI: true,
      })
    })
  }, [])

  return <div ref={mapRef} style={{ width: '100vw', height: '100vh' }} />
}
```

**Dark Map Style:** Use [Google Maps Styling Wizard](https://mapstyle.withgoogle.com/) to export a dark style JSON matching the `#0B0C10` color palette. Import it as `DARK_MAP_STYLE`.

---

### 2. WebSocket Consumer

**File:** `hooks/useDashboardWebSocket.ts`

This hook connects to Ananya's `ws://api/v1/ws/dashboard` and routes incoming events into the Zustand store.

```ts
'use client'
import { useEffect, useRef } from 'react'
import { useResoRouteStore } from '@/store/useResoRouteStore'

export function useDashboardWebSocket() {
  const { updateVolunteer, updateTask, addAILog } = useResoRouteStore()
  const retryDelay = useRef(1000)  // Start at 1s, back off exponentially

  useEffect(() => {
    let ws: WebSocket
    let destroyed = false

    const connect = () => {
      ws = new WebSocket(process.env.NEXT_PUBLIC_WS_URL + '/api/v1/ws/dashboard')

      ws.onopen = () => {
        retryDelay.current = 1000  // Reset backoff on successful connect
      }

      ws.onmessage = (event) => {
        const payload = JSON.parse(event.data)
        switch (payload.event) {
          case 'volunteer_moved':
            updateVolunteer(payload.data)
            break
          case 'task_status_changed':
            updateTask(payload.data)
            break
          case 'ai_dispatch_complete':
            addAILog({
              id: crypto.randomUUID(),
              timestamp: new Date().toLocaleTimeString(),
              message: payload.data.ai_reasoning_log,
              task_id: payload.data.task_id,
              volunteer_id: payload.data.volunteer_id,
            })
            updateTask({ id: payload.data.task_id, status: 'dispatched' })
            break
        }
      }

      ws.onclose = () => {
        if (destroyed) return  // Component unmounted — don't reconnect
        // Exponential backoff: 1s → 2s → 4s → 8s → max 30s
        const delay = Math.min(retryDelay.current, 30000)
        retryDelay.current = delay * 2
        setTimeout(connect, delay)
      }
    }

    connect()
    return () => {
      destroyed = true
      ws?.close()
    }
  }, [])  // Only runs once on mount — stable closure over store actions
}
```

---

### 3. Live Marker Rendering

**Rules:**
| Entity      | Marker Color          | Behavior                         |
|-------------|----------------------|----------------------------------|
| Volunteer (available) | 🟢 `#00FF41` | Static dot               |
| Volunteer (en_route)  | 🟡 `#FFD700` | Animated, moves smoothly |
| Task (critical)       | 🔴 `#FF2A2A` | Pulsing ring animation   |
| Task (low/medium)     | 🔵 `#64FFDA` | Static marker            |

**No Map Stutter Rule:** Use `marker.setPosition()` to animate existing markers — **never delete and recreate markers on state updates**. Maintain a `Map<string, google.maps.Marker>` ref to track markers by ID.

```ts
// In LiveMap.tsx — smooth volunteer movement
const volunteerMarkersRef = useRef<Map<string, google.maps.Marker>>(new Map())

// When volunteer_moved event fires:
if (volunteerMarkersRef.current.has(volunteer.id)) {
  volunteerMarkersRef.current.get(volunteer.id)!.setPosition({ lat, lng })
} else {
  const marker = new google.maps.Marker({ position: { lat, lng }, map, icon: greenDot })
  volunteerMarkersRef.current.set(volunteer.id, marker)
}
```

---

### 4. Manual Override — Drag and Drop

**Behavior:** NGO organizer drags a volunteer marker onto a task marker → triggers the override endpoint.

**Implementation Approach:**
1. Enable `draggable: true` on volunteer markers.
2. On `dragend`, check if the drop position is within 50px of any task marker (use `google.maps.geometry.spherical.computeDistanceBetween`).
3. If a task marker is hit, show a confirmation modal: "Override AI — assign [Volunteer Name] to [Task Title]?"
4. On confirm, call `POST /api/v1/tasks/{task_id}/override` with the volunteer ID.

```ts
marker.addListener('dragend', () => {
  const dropLatLng = marker.getPosition()!
  tasks.forEach((task) => {
    const taskLatLng = new google.maps.LatLng(task.lat, task.lng)
    const dist = google.maps.geometry.spherical.computeDistanceBetween(dropLatLng, taskLatLng)
    if (dist < 100) { // within 100 meters
      openOverrideModal(volunteerId, task.id)
    }
  })
})
```

---

## Page Layout (`app/page.tsx`)

```tsx
// app/page.tsx
import { LiveMap }           from '@/components/LiveMap'
import { AgentActivityFeed } from '@/components/AgentActivityFeed'
import { TopBar }            from '@/components/TopBar'
import { WebSocketInit }     from '@/components/WebSocketInit'  // mounts useDashboardWebSocket

export default function DashboardPage() {
  return (
    <main className="relative w-screen h-screen overflow-hidden bg-background">
      {/* Base layer: full-screen map */}
      <LiveMap />

      {/* Floating UI layers */}
      <div className="absolute inset-0 z-10 pointer-events-none">
        <TopBar />     {/* pointer-events-auto inside */}
        <AgentActivityFeed />  {/* fixed right side, pointer-events-auto */}
      </div>

      <WebSocketInit />
    </main>
  )
}
```

---

## Project Directory Structure

```
web/
├── app/
│   ├── layout.tsx
│   ├── page.tsx              # Dashboard root
│   └── globals.css
├── components/
│   ├── LiveMap.tsx           # [Chandak] Full-screen Google Map
│   ├── AgentActivityFeed.tsx # [Muskan] Scrolling AI log sidebar
│   ├── TaskDetailModal.tsx   # [Muskan] Glassmorphism task modal
│   ├── PriorityBadge.tsx     # [Muskan] Shared UI atom
│   ├── TopBar.tsx            # [Muskan] Header with logo + stats
│   └── WebSocketInit.tsx     # [Chandak] Mounts WS hook
├── hooks/
│   └── useDashboardWebSocket.ts  # [Chandak] WebSocket consumer
├── store/
│   └── useResoRouteStore.ts  # [Muskan] Zustand global state
├── lib/
│   └── api.ts                # Axios/fetch wrapper for REST calls
├── public/
│   └── icons/                # Custom map marker SVGs
├── tailwind.config.ts
├── .env.local.example
└── instruction.md
```

---

## Environment Variables (`.env.local.example`)

```env
NEXT_PUBLIC_GOOGLE_MAPS_API_KEY=your_maps_api_key_here
NEXT_PUBLIC_WS_URL=ws://localhost:8000
NEXT_PUBLIC_API_URL=http://localhost:8000
```

---

## Critical Implementation Notes for Both Leads

1. **Muskan — DO NOT use prop drilling.** All live data (`volunteers`, `tasks`, `aiLogs`) must come from Zustand, not from component props.
2. **Chandak — Marker reconciliation:** Always check `volunteerMarkersRef.current.has(id)` before creating a new marker to avoid duplicates on re-render.
3. **Chandak — API Key Security:** `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY` is exposed to the browser. Restrict it to your domain in the Google Cloud Console.
4. **Muskan — Animations:** Use `@keyframes` in `globals.css` for pulsing task markers and sliding log entries. Avoid heavy animation libraries.
5. **Shared — Font:** Add Inter and JetBrains Mono from Google Fonts in `app/layout.tsx` via the `<link>` tag.
6. **WebSocket Reconnect:** Chandak's WS hook must implement exponential backoff reconnection — the dashboard should never go stale on a network hiccup.



everything should be responssive for phone and tablet and desktop big and small screens both