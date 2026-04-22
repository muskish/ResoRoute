from schemas.triage import TriageResult
from schemas.dispatch import DispatchResult
from utils.distance_matrix import get_travel_times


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

    reasoning: list[str] = []
    
    # ── Non-Emergency Guard ──────────────────────────────────────────────────────
    if not required_skills and priority == "low" and triage_result.incident_type == "other":
        reasoning.append("Task rejected by AI: Determined to be non-emergency / spam (no skills required, low priority).")
        return DispatchResult(
            assigned_volunteer_id=None,
            estimated_eta_seconds=None,
            ai_reasoning_log=" ".join(reasoning),
        )

    reasoning.append(
        f"Pipeline started. {len(available_volunteers)} volunteer(s) available. "
        f"Incident: {triage_result.incident_type} [{priority}]. "
        f"Required skills: {list(required_skills)}."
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

    reasoning.append(
        f"After filtering: {rejected_skill} rejected (skills mismatch), "
        f"{rejected_battery} rejected (battery < {battery_threshold}%). "
        f"{len(candidates)} candidate(s) remain."
    )

    if not candidates:
        reasoning.append("No viable volunteers. Dispatch failed.")
        return DispatchResult(
            assigned_volunteer_id=None,
            estimated_eta_seconds=None,
            ai_reasoning_log=" ".join(reasoning),
        )

    # ── Phase 2: Batch OSRM ETA ──────────────────────────────────────────────────
    origins = [
        (vol.get("current_lat", 0.0), vol.get("current_lng", 0.0))
        for vol in candidates
    ]
    destination = (task_lat, task_lng)

    reasoning.append("Fetching road ETAs via OSRM Table API.")
    etas = await get_travel_times(origins, destination)

    for vol, eta in zip(candidates, etas):
        vol["_eta_seconds"] = eta

    # ── Phase 3: Rank by ETA asc, then battery desc ───────────────────────────────
    candidates.sort(key=lambda v: (v["_eta_seconds"], -v.get("battery_level", 0)))

    winner = candidates[0]
    winner_eta = winner["_eta_seconds"]
    winner_name = winner.get("name", winner.get("id", "Unknown"))
    winner_battery = winner.get("battery_level", "?")

    reasoning.append(
        f"Ranked {len(candidates)} candidate(s) by ETA. "
        f"Winner: {winner_name} | ETA: {winner_eta}s | Battery: {winner_battery}%. "
        f"Optimal dispatch confirmed."
    )

    return DispatchResult(
        assigned_volunteer_id=winner.get("id"),
        estimated_eta_seconds=winner_eta,
        ai_reasoning_log=" ".join(reasoning),
    )
