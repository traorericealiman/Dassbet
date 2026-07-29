import os
from supabase import create_client, Client
from dotenv import load_dotenv

load_dotenv()

# Client service_role — accès direct aux tables, bypass RLS
supabase: Client = create_client(
    os.environ["SUPABASE_URL"],
    os.environ["SUPABASE_SERVICE_ROLE_KEY"],
)
