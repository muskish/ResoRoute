import firebase_admin
from firebase_admin import credentials, messaging
from app.core.config import settings
import os
import json

_initialized = False

def init_firebase():
    global _initialized
    if _initialized:
        return
    
    cred = None
    
    # Try initializing with JSON string first
    if settings.FIREBASE_SERVICE_ACCOUNT_JSON:
        try:
            cert_dict = json.loads(settings.FIREBASE_SERVICE_ACCOUNT_JSON)
            cred = credentials.Certificate(cert_dict)
            print("[FCM] Initializing with service account JSON string.")
        except Exception as e:
            print(f"[FCM] Error parsing FIREBASE_SERVICE_ACCOUNT_JSON: {e}")

    # Fallback to file path if JSON string didn't work
    if not cred and settings.FIREBASE_CREDENTIALS_PATH:
        if os.path.exists(settings.FIREBASE_CREDENTIALS_PATH):
            try:
                cred = credentials.Certificate(settings.FIREBASE_CREDENTIALS_PATH)
                print(f"[FCM] Initializing with certificate file: {settings.FIREBASE_CREDENTIALS_PATH}")
            except Exception as e:
                print(f"[FCM] Error loading credentials file: {e}")
        else:
            print(f"[FCM] WARNING: FIREBASE_CREDENTIALS_PATH ({settings.FIREBASE_CREDENTIALS_PATH}) not found.")

    if cred:
        try:
            firebase_admin.initialize_app(cred)
            _initialized = True
            print("[FCM] Firebase Admin SDK initialized successfully.")
        except Exception as e:
            print(f"[FCM] Error initializing Firebase: {e}")
    else:
        print("[FCM] WARNING: No Firebase credentials provided. FCM disabled.")

def send_fcm_notification(token: str, title: str, body: str, data: dict = None):
    """
    Sends a push notification via Firebase Cloud Messaging.
    The 'data' dict should contain flat strings.
    """
    if not _initialized:
        print("[FCM] Skip sending: Firebase not initialized.")
        return False
    
    if not token:
        print("[FCM] Skip sending: No token provided.")
        return False

    # Ensure all data values are strings (messaging.Message requirement)
    clean_data = {k: str(v) for k, v in (data or {}).items()}
    
    message = messaging.Message(
        notification=messaging.Notification(
            title=title,
            body=body,
        ),
        data=clean_data,
        token=token,
    )
    
    try:
        response = messaging.send(message)
        print(f"[FCM] Successfully sent message: {response}")
        return True
    except Exception as e:
        print(f"[FCM] Error sending FCM message: {e}")
        return False
