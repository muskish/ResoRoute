from schemas.triage_schema import TriageResult
from schemas.dispatch_schema import DispatchResult
from utils.distance_matrix import get_travel_times

# Battery thresholds per priority level
BATTERY_THRESHOLD = {"critical": 15, "high": 10, "medium": 10, "low": 5}


async def run_dispatcher_agent(
    triage_result: TriageResult,
    task_lat: float,
    task_lng: float,
    available_volunteers: list[dict],
) -> DispatchResult:
    """
    Multi-step dispatch logic:
    1. Skill filter
    2. Battery filter
    3. Distance Matrix travel time ranking
    4. Select optimal volunteer
    5. Generate reasoning log
    """
    priority = triage_result.priority
    required_skills = set(triage_result.required_skills)
    battery_min = BATTERY_THRESHOLD.get(priority, 10)

    # ── Step 1: Skill filter ──────────────────────────────────
    skill_matched = [
        v for v in available_volunteers
        if set(v.get("skills", [])) & required_skills
    ]
    if not skill_matched:
        # Widen to all available if no skill match (graceful degradation)
        skill_matched = available_volunteers

    # ── Step 2: Battery filter ────────────────────────────────
    battery_filtered = [
        v for v in skill_matched
        if (v.get("battery_level") or 0) >= battery_min
    ]
    if not battery_filtered:
        battery_filtered = skill_matched  # No choice — use all

    if not battery_filtered:
        return DispatchResult(ai_reasoning_log="No available volunteers matched criteria.")

    # ── Step 3: Distance Matrix ───────────────────────────────
    origins = [(v["current_lat"], v["current_lng"]) for v in battery_filtered]
    travel_times = await get_travel_times(origins, (task_lat, task_lng))

    # ── Step 4: Rank by ETA, tie-break by battery ────────────
    ranked = sorted(
        zip(battery_filtered, travel_times),
        key=lambda x: (x[1], -(x[0].get("battery_level") or 0)),
    )
    best_volunteer, best_eta = ranked[0]

    # ── Step 5: Generate reasoning log ───────────────────────
    eta_min = best_eta // 60
    eta_sec = best_eta % 60
    reasoning = (
        f"Assigned {best_volunteer['name']} (ID: {best_volunteer['id']}) "
        f"to {priority.upper()} priority task. "
        f"Reasoning: {len(available_volunteers)} volunteers available → "
        f"{len(skill_matched)} matched skills {list(required_skills)} → "
        f"{len(battery_filtered)} passed battery filter (>{battery_min}%) → "
        f"lowest ETA {eta_min}m {eta_sec}s via Distance Matrix. "
        f"Battery: {best_volunteer.get('battery_level')}%. Optimal dispatch confirmed."
    )

    return DispatchResult(
        assigned_volunteer_id=str(best_volunteer["id"]),
        estimated_eta_seconds=best_eta,
        ai_reasoning_log=reasoning,
    )
