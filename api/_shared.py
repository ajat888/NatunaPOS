import os
import requests

SUPABASE_URL = os.environ.get('SUPABASE_URL', '').rstrip('/')
SUPABASE_ANON_KEY = os.environ.get('SUPABASE_ANON_KEY', '')


def verify_jwt(jwt):
    if not jwt:
        return None
    try:
        r = requests.get(
            f'{SUPABASE_URL}/auth/v1/user',
            headers={
                'apikey': SUPABASE_ANON_KEY,
                'Authorization': f'Bearer {jwt}',
            },
            timeout=10,
        )
        if r.status_code != 200:
            return None
        return r.json().get('id')
    except Exception:
        return None
