-- Create each day's jobs automatically at 05:01 Cambodia time (22:01 UTC the day before).
-- First enable the extension: Supabase → Database → Extensions → search "pg_cron" → enable.
select cron.schedule('cleanops-daily-jobs', '1 22 * * *', $$ select generate_daily_tasks(app_today()) $$);

-- Make today's jobs right now (safe to run more than once):
select generate_daily_tasks(app_today());

-- To stop the schedule:   select cron.unschedule('cleanops-daily-jobs');

-- HPM One (only if hpmone.sql is loaded): every 5 minutes, send late tasks up the reporting line.
select cron.schedule('hpmone-escalate', '*/5 * * * *', $$ select one_escalate() $$);
-- To stop it:   select cron.unschedule('hpmone-escalate');
