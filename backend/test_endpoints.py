import httpx
import asyncio
from jose import jwt
from datetime import datetime, timedelta, timezone
import json

BASE_URL = "http://localhost:8000"

async def test_api():
    print("🚀 Starting ResoRoute API Tests...")
    
    async with httpx.AsyncClient(base_url=BASE_URL) as client:
        # 1. Test Healthcheck
        print("\n[1] Testing Health Endpoint...")
        try:
            r = await client.get("/health")
            print(f"Status: {r.status_code} - {r.json()}")
            if r.status_code != 200:
                print("❌ Backend is not running! Please run it in another terminal first.")
                return
        except Exception as e:
            print(f"❌ Could not connect to backend. Is it running? Error: {e}")
            return

        # 2. Test Registration (Volunteer)
        print("\n[2] Testing Registration...")
        test_email = f"test_{int(datetime.now().timestamp())}@resoroute.com"
        reg_payload = {
            "name": "Test Volunteer",
            "email": test_email,
            "phone": f"+9198{int(datetime.now().timestamp()) % 100000000:08d}",
            "password": "securepass",
            "skills": ["medical", "rescue"]
        }
        r = await client.post("/api/v1/auth/register", json=reg_payload)
        print(f"Status: {r.status_code}")
        if r.status_code == 201:
            print("✅ Registration successful!")
            vol_data = r.json()
            volunteer_id = vol_data["volunteer_id"]
        else:
            print(f"❌ Registration failed: {r.text}")
            return

        # 3. Test Login (Volunteer)
        print("\n[3] Testing Login...")
        login_payload = {
            "email": test_email,
            "password": "securepass"
        }
        r = await client.post("/api/v1/auth/login", json=login_payload)
        print(f"Status: {r.status_code}")
        if r.status_code == 200:
            print("✅ Login successful!")
            vol_token = r.json()["access_token"]
        else:
            print(f"❌ Login failed: {r.text}")
            return

        # 4. Test Fetching Volunteer Profile (Requires Auth)
        print("\n[4] Testing Volunteer Profile Access...")
        headers = {"Authorization": f"Bearer {vol_token}"}
        r = await client.get(f"/api/v1/volunteers/{volunteer_id}", headers=headers)
        print(f"Status: {r.status_code}")
        if r.status_code == 200:
            print("✅ Profile fetched successfully!")
        else:
            print(f"❌ Profile fetch failed: {r.text}")
            
        # 5. Test Creating a Task (Requires Admin Privilege)
        print("\n[5] Testing Task Creation (Requires Admin)...")
        # We simulate an admin token directly since the registration endpoint only creates volunteers currently.
        from app.core.security import create_access_token
        admin_token = create_access_token(subject=volunteer_id, role="admin")
        admin_headers = {"Authorization": f"Bearer {admin_token}"}
        
        task_payload = {
            "title": "Emergency Flood Rescue",
            "description": "Rising waters near Sector 4.",
            "lat": 19.0760,
            "lng": 72.8777
        }
        r = await client.post("/api/v1/tasks", json=task_payload, headers=admin_headers)
        print(f"Status: {r.status_code}")
        if r.status_code == 201:
            print("✅ Task creation successful (with Admin badge)!")
            task_id = r.json()["task_id"]
        else:
            print(f"❌ Task creation failed: {r.text}")
            
        # 6. Test Modifying Task as a Volunteer (Should FAIL since they are not assigned)
        print("\n[6] Testing Unauthorized Task Update (Volunteer updating unassigned task)...")
        status_payload = {"status": "in_progress"}
        r = await client.patch(f"/api/v1/tasks/{task_id}/status", json=status_payload, headers=headers)
        print(f"Status: {r.status_code} (Expected 403/Forbidden)")
        if r.status_code == 403:
            print("✅ Security block worked correctly!")
        else:
            print("❌ Security failure! Volunteer was able to modify a task they do not own.")
        
        print("\n🎉 Basic Test Suite Completed.")

if __name__ == "__main__":
    asyncio.run(test_api())
