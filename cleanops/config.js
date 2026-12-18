/* HPM CleanOps settings.
   Leave both values empty to run the DEMO (made-up data, nothing leaves the phone).
   To go live, paste the two values from Supabase → Project Settings → API:
     SUPABASE_URL      = "Project URL"        e.g. https://abcdefgh.supabase.co
     SUPABASE_ANON_KEY = "anon public" key    (this key is safe to publish; the database rules protect the data)
   Never put the "service_role" key here. */
window.CLEANOPS_CONFIG = {
  SUPABASE_URL: '',
  SUPABASE_ANON_KEY: '',
};
window.LIVE = !!(window.CLEANOPS_CONFIG.SUPABASE_URL && window.CLEANOPS_CONFIG.SUPABASE_ANON_KEY);
