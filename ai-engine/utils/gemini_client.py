import os
import asyncio
from google import genai
from google.genai import types
from dotenv import load_dotenv

load_dotenv()

# Singleton Gemini client — import from here everywhere
client = genai.Client(api_key=os.environ["GOOGLE_API_KEY"])
MODEL_ID = os.getenv("GEMINI_MODEL", "gemini-2.5-flash-preview-04-17")


async def generate_json(system_prompt: str, user_message: str) -> str:
    """
    Calls Gemini 2.5 Flash with JSON mode enforced.
    Returns raw JSON string — no markdown fences.
    Runs the synchronous SDK call in a thread to avoid blocking the async event loop.
    """
    def _call():
        response = client.models.generate_content(
            model=MODEL_ID,
            contents=user_message,
            config=types.GenerateContentConfig(
                system_instruction=system_prompt,
                response_mime_type="application/json",
                temperature=0.1,   # Low = deterministic triage decisions
            ),
        )
        return response.text

    return await asyncio.to_thread(_call)
