import os
import asyncio
from google import genai
from google.genai import types
from dotenv import load_dotenv

load_dotenv()

_api_key = os.environ.get("GOOGLE_API_KEY")

# Lazy singleton — only crash if actually used without key
_client: genai.Client | None = None

def get_client() -> genai.Client:
    global _client
    if _client is None:
        if not _api_key:
            raise EnvironmentError(
                "[gemini_client] GOOGLE_API_KEY is not set. "
                "Add it to ai-engine/.env before calling Gemini."
            )
        _client = genai.Client(api_key=_api_key)
    return _client

MODEL_ID = os.getenv("GEMINI_MODEL", "gemini-2.5-flash-preview-04-17")


async def generate_json(system_prompt: str, user_message: str, response_schema=None) -> str:
    """
    Calls Gemini 2.5 Flash with JSON mode enforced.
    Returns raw JSON string — no markdown fences.
    Runs the synchronous SDK call in a thread to avoid blocking the async event loop.

    Args:
        system_prompt: The system instruction for the model.
        user_message:  The user/emergency text.
        response_schema: Optional Pydantic model class to enforce structured output.
    """
    client = get_client()

    def _call():
        config = types.GenerateContentConfig(
            system_instruction=system_prompt,
            response_mime_type="application/json",
            temperature=0.1,
        )
        if response_schema is not None:
            config.response_schema = response_schema

        response = client.models.generate_content(
            model=MODEL_ID,
            contents=user_message,
            config=config,
        )
        return response.text

    return await asyncio.to_thread(_call)
