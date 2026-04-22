import asyncio
import os
from dotenv import load_dotenv

# Load `.env` file since GEMINI_API_KEY is required
load_dotenv()

from orchestrator import run_dispatch_pipeline

async def test_run():
    task_description = "Massive pileup on Highway 1. Cars on fire, people trapped inside. Send help immediately."
    task_lat = 19.1121
    task_lng = 72.8420
    task_id = "test-1234"
    
    # Mock some volunteers
    volunteers = [
        {
            "id": "v-1",
            "name": "Arjun",
            "skills": ["counseling"],
            "battery_level": 100,
            "current_lat": 19.1555,
            "current_lng": 72.9000
        },
        {
            "id": "v-2",
            "name": "Priya (Paramedic)",
            "skills": ["medical", "heavy_lifting", "rescue"],
            "battery_level": 89,
            "current_lat": 19.1100,  # Very close
            "current_lng": 72.8400
        },
        {
            "id": "v-3",
            "name": "Rahul",
            "skills": ["medical"],
            "battery_level": 8,  # Too low battery, should be filtered out
            "current_lat": 19.1125,
            "current_lng": 72.8415
        }
    ]
    
    print("Running AI Engine Test...")
    result = await run_dispatch_pipeline(
        task_description=task_description,
        task_lat=task_lat,
        task_lng=task_lng,
        task_id=task_id,
        available_volunteers=volunteers
    )
    
    import json
    print("\n--- Final Pipeline Result ---")
    print(json.dumps(result, indent=2))

if __name__ == "__main__":
    asyncio.run(test_run())
