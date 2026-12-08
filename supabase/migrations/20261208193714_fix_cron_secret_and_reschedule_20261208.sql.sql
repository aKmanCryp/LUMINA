-- Fix cron secret handling and reschedule the generation queue cron.
-- The cron job reads project_url and cron_secret from app_settings at runtime.
-- Rows are seeded here: cron_secret with a random 64-hex value, project_url with
-- this project's host. The cron_secret value must also be loaded as an edge
-- function secret named CRON_SECRET (manual step for the admin).

INSERT INTO public.app_settings (key, value)
VALUES
  ('cron_secret', to_jsonb(encode(gen_random_bytes(32), 'hex'))),
  ('project_url', to_jsonb('pbxkpvjeznpavpxdxlma.supabase.co'::text))
ON CONFLICT (key) DO UPDATE SET value = excluded.value, updated_at = now();

SELECT cron.unschedule('process-generation-queue');

SELECT cron.schedule(
  'process-generation-queue',
  '*/2 * * * *',
  $cron$
  SELECT net.http_post(
    url := 'https://' || COALESCE(
      (SELECT value #>> '{}' FROM public.app_settings WHERE key = 'project_url'),
      'localhost'
    ) || '/functions/v1/process-queue',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'X-Cron-Secret', COALESCE(
        (SELECT value #>> '{}' FROM public.app_settings WHERE key = 'cron_secret'),
        ''
      )
    ),
    body := '{}'::jsonb
  )
  $cron$
);
