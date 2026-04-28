import math
import httpx

# Free public OSRM — no API key required
_OSRM_BASE = "http://router.project-osrm.org/route/v1/driving"


async def get_travel_times(
    origins: list[tuple[float, float]],   # [(lat, lng), ...]
    destination: tuple[float, float],
) -> list[int]:
    """
    Calls the free OSRM Table API for multiple origins → single destination.
    Returns travel_time_seconds per origin (same order as input).
    Falls back to Haversine straight-line distance if the API call fails.
    """
    dest_lat, dest_lng = destination

    # Build the OSRM Table request:
    # coordinates = all origins + destination (destination is the last point)
    coords = [f"{lng},{lat}" for lat, lng in origins]
    coords.append(f"{dest_lng},{dest_lat}")
    dest_index = len(origins)  # Last index is the destination

    # sources = 0..N-1, destinations = N (the task location)
    sources = ";".join(str(i) for i in range(len(origins)))
    url = (
        f"{_OSRM_BASE}table/v1/driving/"
        f"{';'.join(coords)}"
        f"?sources={sources}&destinations={dest_index}&annotations=duration"
    )

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            resp = await client.get(url)
            if resp.status_code == 200:
                data = resp.json()
                if data.get("code") == "Ok":
                    # durations[i][0] = seconds from origin[i] to destination
                    return [
                        int(row[0]) if row[0] is not None else _haversine_seconds(origins[i], destination)
                        for i, row in enumerate(data["durations"])
                    ]
    except Exception as e:
        print(f"[OSRM Table Error] {e} — falling back to Haversine")

    # Full fallback if OSRM unreachable
    return [_haversine_seconds(o, destination) for o in origins]


def _haversine_seconds(origin: tuple[float, float], dest: tuple[float, float]) -> int:
    """Straight-line distance → seconds assuming 30 km/h average urban speed."""
    R = 6_371_000  # Earth radius in metres
    lat1, lon1 = math.radians(origin[0]), math.radians(origin[1])
    lat2, lon2 = math.radians(dest[0]), math.radians(dest[1])
    dlat, dlon = lat2 - lat1, lon2 - lon1
    a = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    distance_m = R * 2 * math.asin(math.sqrt(a))
    speed_ms = 30_000 / 3600  # 30 km/h in m/s
    return int(distance_m / speed_ms)


def haversine_km(origin: tuple[float, float], dest: tuple[float, float]) -> float:
    """Returns straight-line distance in kilometres between two lat/lng points."""
    R = 6_371.0
    lat1, lon1 = math.radians(origin[0]), math.radians(origin[1])
    lat2, lon2 = math.radians(dest[0]), math.radians(dest[1])
    dlat, dlon = lat2 - lat1, lon2 - lon1
    a = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    return R * 2 * math.asin(math.sqrt(a))
