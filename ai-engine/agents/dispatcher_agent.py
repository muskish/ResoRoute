from schemas.triage import TriageResult
from schemas.dispatch import DispatchResult
from utils.distance_matrix import get_travel_times, haversine_km


async def run_dispatcher_agent(
    triage_result: TriageResult,
    task_lat: float,
    task_lng: float,
    available_volunteers: list[dict],
) -> DispatchResult:
    """
    Multi-step dispatcher:
      1. Skill filter  — must intersect at least one required_skill
      2. Battery filter — critical: >15%, else >10%
      3. OSRM batch ETA — road travel time for all candidates in one API call
      4. Ranking — lowest ETA wins; tie-break by highest battery
    """
    required_skills = set(triage_result.required_skills)
    priority = triage_result.priority.lower()
    battery_threshold = 15 if priority == "critical" else 10

    # ── Non-Emergency Guard ──────────────────────────────────────────────────────
    if not required_skills and priority == "low" and triage_result.incident_type == "other":
        return DispatchResult(
            assigned_volunteer_id=None,
            estimated_eta_seconds=None,
            ai_reasoning_log=(
                "This task was reviewed and classified as non-urgent or general information. "
                "No dispatch was needed — no volunteers were alerted."
            ),
        )

    # ── Phase 1: Skill & Battery Filter ──────────────────────────────────────────
    candidates: list[dict] = []
    rejected_skill, rejected_battery = 0, 0

    for vol in available_volunteers:
        vol_skills = set(vol.get("skills", []))
        battery = vol.get("battery_level", 0)

        if required_skills and not vol_skills.intersection(required_skills):
            rejected_skill += 1
            continue

        if battery < battery_threshold:
            rejected_battery += 1
            continue

        candidates.append(vol)

    if not candidates:
        parts = []
        if rejected_skill:
            parts.append(f"{rejected_skill} volunteer(s) didn't have the right skills for this emergency")
        if rejected_battery:
            parts.append(f"{rejected_battery} volunteer(s) were skipped due to low battery (under {battery_threshold}%)")
        reason = " and ".join(parts) if parts else "No volunteers were available"
        return DispatchResult(
            assigned_volunteer_id=None,
            estimated_eta_seconds=None,
            ai_reasoning_log=(
                f"Unfortunately, no one could be dispatched right now. {reason}. "
                "Please check back shortly or contact your coordinator."
            ),
        )

    # ── Phase 2: Batch OSRM ETA ──────────────────────────────────────────────────
    origins = [
        (vol.get("current_lat", 0.0), vol.get("current_lng", 0.0))
        for vol in candidates
    ]
    destination = (task_lat, task_lng)
    etas = await get_travel_times(origins, destination)

    for vol, eta in zip(candidates, etas):
        vol["_eta_seconds"] = eta
        vol["_distance_km"] = haversine_km(
            (vol.get("current_lat", 0.0), vol.get("current_lng", 0.0)),
            destination
        )

    # ── Phase 3: Rank by ETA asc, then battery desc ───────────────────────────────
    candidates.sort(key=lambda v: (v["_eta_seconds"], -v.get("battery_level", 0)))

    winner = candidates[0]
    winner_eta_s  = winner["_eta_seconds"]
    winner_name   = winner.get("name", "You")
    winner_battery= winner.get("battery_level", "?")
    winner_dist_km= round(winner["_distance_km"], 1)
    winner_skills = ", ".join(winner.get("skills", [])) or "general"

    # Format ETA nicely
    if winner_eta_s < 60:
        eta_str = "less than a minute away"
    elif winner_eta_s < 3600:
        eta_str = f"about {winner_eta_s // 60} minute(s) away"
    else:
        eta_str = f"about {winner_eta_s // 3600} hour(s) away"

    # Build the human-readable reasoning
    priority_label = {"critical": "life-threatening", "high": "urgent", "medium": "moderate", "low": "low-priority"}.get(priority, priority)
    skills_needed  = ", ".join(required_skills) if required_skills else "general assistance"

    reasoning = (
        f"The AI reviewed this {priority_label} {triage_result.incident_type} emergency "
        f"requiring {skills_needed} skills. "
        f"Out of {len(available_volunteers)} available volunteer(s), "
    )
    if rejected_skill:
        reasoning += f"{rejected_skill} were skipped (wrong skills), "
    if rejected_battery:
        reasoning += f"{rejected_battery} were skipped (low battery), "

    reasoning += (
        f"and {winner_name} was selected as the best match. "
        f"You are approximately {winner_dist_km} km from the scene and {eta_str} by road. "
        f"Your relevant skills ({winner_skills}) make you the right person for this. "
        f"Current battery: {winner_battery}%. Please respond immediately."
    )

    return DispatchResult(
        assigned_volunteer_id=winner.get("id"),
        estimated_eta_seconds=winner_eta_s,
        ai_reasoning_log=reasoning,
    )
