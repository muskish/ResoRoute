import firebase_admin
from firebase_admin import credentials, messaging
from app.core.config import settings
import os

_initialized = False

def init_firebase():
    global _initialized
    if _initialized:
        return
    
    if settings.FIREBASE_CREDENTIALS_PATH and os.path.exists(settings.FIREBASE_CREDENTIALS_PATH):
        try:
            cred = credentials.Certificate(settings.FIREBASE_CREDENTIALS_PATH)
            firebase_admin.initialize_app(cred)
            _initialized = True
            print("[FCM] Firebase Admin SDK initialized successfully.")
        except Exception as e:
            print(f"[FCM] Error initializing Firebase: {e}")
    else:
        print(f"[FCM] WARNING: FIREBASE_CREDENTIALS_PATH ({settings.FIREBASE_CREDENTIALS_PATH}) not found or invalid. FCM disabled.")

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
