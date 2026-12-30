/* Queen Store — Supabase browser client.
 * Publishable keys are intended for client-side use. Never place a secret/service_role key here.
 */
(function () {
  const SUPABASE_URL = 'https://obxjsceupiscxmwxbdde.supabase.co';
  const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_mcHLvSP6fS5HmrqiYjoLWw_6AbRNS9e';

  if (!window.supabase || typeof window.supabase.createClient !== 'function') {
    console.error('[Queen Store] Supabase SDK did not load. Check your internet connection.');
    window.queenSupabase = null;
    return;
  }

  window.queenSupabase = window.supabase.createClient(
    SUPABASE_URL,
    SUPABASE_PUBLISHABLE_KEY,
    {
      auth: {
        autoRefreshToken: true,
        persistSession: true,
        detectSessionInUrl: true
      }
    }
  );

  console.info('[Queen Store] Supabase client initialized.');
})();
