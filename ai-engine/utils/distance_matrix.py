import os
import httpx
from dotenv import load_dotenv

load_dotenv()

DISTANCE_MATRIX_URL = "https://maps.googleapis.com/maps/api/distancematrix/json"
API_KEY = os.getenv("GOOGLE_DISTANCE_MATRIX_API_KEY", "")


async def get_travel_times(
    origins: list[tuple[float, float]],   # [(lat, lng), ...]
    destination: tuple[float, float],
) -> list[int]:
    """
    Calls Google Distance Matrix API.
    Returns list of travel_time_seconds per origin (in same order as input).
    Falls back to Haversine straight-line distance if API call fails.
    """
    if not API_KEY:
        print("⚠️  No Distance Matrix API key — using Haversine fallback")
        return [_haversine_seconds(o, destination) for o in origins]

    origins_str = "|".join(f"{lat},{lng}" for lat, lng in origins)
    dest_str = f"{destination[0]},{destination[1]}"

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            resp = await client.get(DISTANCE_MATRIX_URL, params={
                "origins": origins_str,
                "destinations": dest_str,
                "mode": "driving",
                "key": API_KEY,
            })
            resp.raise_for_status()
            data = resp.json()

        times = []
        for row in data.get("rows", []):
            elements = row.get("elements", [{}])
            el = elements[0] if elements else {}
            if el.get("status") == "OK":
                times.append(el["duration"]["value"])   # seconds
            else:
                # Fallback for this particular origin
                times.append(_haversine_seconds(origins[len(times)], destination))
        return times

    except Exception as e:
        print(f"Distance Matrix API failed: {e} — using Haversine fallback")
        return [_haversine_seconds(o, destination) for o in origins]


def _haversine_seconds(origin: tuple[float, float], dest: tuple[float, float]) -> int:
    """Straight-line distance converted to seconds assuming 30 km/h average."""
    import math
    R = 6371000  # Earth radius in metres
    lat1, lon1 = math.radians(origin[0]), math.radians(origin[1])
    lat2, lon2 = math.radians(dest[0]), math.radians(dest[1])
    dlat, dlon = lat2 - lat1, lon2 - lon1
    a = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    distance_m = R * 2 * math.asin(math.sqrt(a))
    SPEED_MS = 30_000 / 3600   # 30 km/h in m/s
    return int(distance_m / SPEED_MS)
