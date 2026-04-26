from slowapi import Limiter
from slowapi.util import get_remote_address

# We use the client's IP address (get_remote_address) as the unique identifier for rate limiting.
limiter = Limiter(key_func=get_remote_address)
