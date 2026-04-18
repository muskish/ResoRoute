# Mobile Ground-Ops (Flutter)

**Lead:** Raunak
**Mission:** Build the "boots on the ground" offline-capable mobile terminal for field volunteers.

---

## Core Features

### 1. Real-time Telemetry
- The app **must** ping background GPS coordinates and battery level to the backend WebSocket **every 30 seconds**.
- Use the `geolocator` package for GPS and `battery_plus` for battery level.
- This must continue functioning even when the app is in the background — use a background isolate or `flutter_background_service`.

### 2. Turn-by-Turn Navigation
- Integrate `google_maps_flutter` to route the volunteer to their assigned emergency.
- Draw a `Polyline` on the map from the volunteer's current position to the task's `lat`/`lng`.
- Use the **Google Directions API** to fetch the actual road-based route (not straight-line).
- Display ETA and distance remaining on a bottom sheet overlay.

### 3. Offline Caching (CRUCIAL)
- Use `Hive` or `sqflite` for local persistence.
- If the volunteer enters a cellular dead zone, the app **must retain**:
  - The active `task_id`
  - The full encoded polyline of the route
  - Emergency contact details for the task
- Queue location pings locally; flush to the backend WebSocket when connectivity is restored.
- Use `connectivity_plus` to detect network state changes.

### 4. One-Handed UI
- The UI must be **high-contrast** and scannable in chaotic, bright-outdoor environments.
- Use **large swipe-to-confirm action buttons** for critical actions (e.g., "Accept Task", "Mark Complete").
- Minimum touch target size: **56px height** for all interactive elements.
- All critical info (task title, priority, ETA) must be visible **above the fold** on a standard phone screen.

---

## Color Palette (`Theme.dart`)

| Role              | Hex Code   | Usage                        |
|-------------------|------------|------------------------------|
| Background        | `#0B0C10`  | Scaffold background          |
| Surface           | `#1F2833`  | Cards, bottom sheets         |
| Primary (Active)  | `#00FF41`  | CTAs, available status       |
| Secondary (Info)  | `#64FFDA`  | Info chips, low-priority tag |
| Critical Alert    | `#FF2A2A`  | Danger banners, high-priority|

```dart
// lib/core/theme/app_theme.dart
import 'package:flutter/material.dart';

class AppColors {
  static const background  = Color(0xFF0B0C10);
  static const surface     = Color(0xFF1F2833);
  static const primary     = Color(0xFF00FF41);
  static const secondary   = Color(0xFF64FFDA);
  static const critical    = Color(0xFFFF2A2A);
}
```

---

## Data Contract — WebSocket Payload (Outbound to Backend)

The app connects to:
```
ws://<BACKEND_HOST>/api/v1/ws/volunteers/{volunteer_id}
```

**Every 30 seconds, send:**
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

**`status` options:** `available` | `en_route` | `busy` | `offline`

**Inbound from Backend (Listen for this event):**
```json
{
  "event": "dispatch_alert",
  "data": {
    "task_id": "UUID",
    "task_title": "Medical Emergency - Dharavi Sector 4",
    "priority": "critical",
    "lat": 19.0420,
    "lng": 72.8550,
    "emergency_contact": "+91-9876543210",
    "ai_reasoning": "Assigned based on 3 min ETA and matching medical skill."
  }
}
```

---

## Recommended Package Dependencies (`pubspec.yaml`)

```yaml
dependencies:
  flutter:
    sdk: flutter
  google_maps_flutter: ^2.5.0
  geolocator: ^11.0.0
  battery_plus: ^6.0.0
  hive_flutter: ^1.1.0
  connectivity_plus: ^6.0.0
  web_socket_channel: ^2.4.0
  flutter_background_service: ^5.0.0
  flutter_local_notifications: ^17.0.0
  firebase_core: ^3.0.0
  firebase_messaging: ^15.0.0    # FCM — for push when app is force-killed
  http: ^1.2.0
  flutter_secure_storage: ^9.0.0
  provider: ^6.1.0               # Or flutter_riverpod — for state management
```

---

## Recommended Directory Structure

```
mobile/
├── lib/
│   ├── core/
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   ├── services/
│   │   │   ├── websocket_service.dart    # Manages WS connection & ping loop
│   │   │   ├── location_service.dart     # Background GPS polling
│   │   │   └── cache_service.dart        # Hive offline caching
│   │   └── constants.dart
│   ├── features/
│   │   ├── auth/
│   │   │   └── login_screen.dart
│   │   ├── map/
│   │   │   └── map_screen.dart           # Google Maps + route polyline
│   │   ├── task/
│   │   │   ├── task_detail_screen.dart
│   │   │   └── swipe_confirm_button.dart # Custom large swipe widget
│   │   └── dashboard/
│   │       └── volunteer_home_screen.dart
│   └── main.dart
├── pubspec.yaml
└── instruction.md
```

---

## Key Implementation Notes

1. **Background Service:** Initialize `flutter_background_service` in `main.dart`. The 30-second ping loop should live inside the background isolate so it survives app minimization.
2. **JWT Auth:** On login, store the JWT in `flutter_secure_storage`. Attach it as a query param or header when opening the WebSocket connection.
3. **FCM Token Registration (Critical for Force-Kill):** After login, call `FirebaseMessaging.instance.getToken()` to retrieve the device FCM token, then immediately `PATCH /api/v1/volunteers/{id}/fcm-token` to store it in the backend. This is the fallback channel when the WebSocket is dead (app force-killed by OS).
4. **Dispatch Alert (Two layers):**
   - **WebSocket (App running/background):** When a `dispatch_alert` event is received, show a `flutter_local_notifications` full-screen notification. Tapping opens `task_detail_screen`.
   - **FCM (App force-killed):** Listen to `FirebaseMessaging.onBackgroundMessage` and `FirebaseMessaging.onMessageOpenedApp` to handle the alert when the OS killed the app.
5. **Task Rejected Event:** Also listen for `{"event": "task_reassigned"}` on the WebSocket — this fires when an admin overrides the AI and your volunteer is de-assigned. Show a brief red banner: "Task reassigned by coordinator."
6. **Battery Guard:** Locally check battery level before accepting a task. Warn the user if battery < 20%.
7. **Testing Checklist:**
   - Enable airplane mode mid-task — verify route and task data survive.
   - Force-kill the app — verify FCM notification still arrives.
   - Open the app from the FCM notification — verify it opens the correct `task_detail_screen`.
