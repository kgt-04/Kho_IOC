-- ==============================================================================
-- Script: post_restore_sanitize.sql
-- Purpose: Sanitize UAT database post-restore to prevent syncing to Production
-- Reference: README.txt from dump export
-- ==============================================================================

BEGIN;

-- 1. Disable SSO pointing to production systems
UPDATE public.platform_setting
SET value = 'false'
WHERE key LIKE 'sso%.enabled';

-- 2. Inspect external datasource and report targets (verify or clear if pointing to prod)
SELECT * FROM public.report_datasource;
SELECT * FROM public.report_form_target;

COMMIT;
