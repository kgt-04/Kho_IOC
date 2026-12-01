-- =============================================================================
-- Tạo role CHỈ ĐỌC `dwh_reader` trên CSDL NGUỒN (ioc_laocai) cho DWH/dbt.
-- Chạy (1 lần, idempotent):
--   docker exec -i ioc-laocai-pg18 psql -U postgres -d ioc_laocai \
--     -v pw="$DWH_SRC_READER_PASSWORD" -f - < infra/postgres/create-source-reader.sql
--
-- Nguyên tắc: đặc quyền tối thiểu. Cột/bảng nhạy cảm KHÔNG được cấp quyền,
-- nên dù có lỗi trong dbt cũng không thể đọc được.
-- =============================================================================
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'dwh_reader') THEN
    CREATE ROLE dwh_reader LOGIN;
  END IF;
END $$;
ALTER ROLE dwh_reader PASSWORD :'pw';
ALTER ROLE dwh_reader SET default_transaction_read_only = on;
ALTER ROLE dwh_reader SET statement_timeout = '10min';

GRANT CONNECT ON DATABASE ioc_laocai TO dwh_reader;

DO $$
DECLARE
  s text; t text; cols text;
  -- Schema cấp SELECT toàn bộ bảng (không chứa dữ liệu nhạy cảm)
  open_schemas text[] := ARRAY[
    'tinh_uy','skhcn','ioc_dean_xhcn',
    'ioc_stc_bieu','ioc_phuonglaocai_bieu','ioc_xatranyen_bieu',
    'ioc_khcnbc_bieu','ioc_snnmt_bieu','ioc_ttcntt_bieu','ioc_syt_bieu'];
  engine_schemas text[] := ARRAY['phuonglaocai','xatranyen','khcnbc','snnmt','syt'];
  -- Bảng public được phép đọc nguyên bảng
  public_open text[] := ARRAY[
    'AspNetRoles','AspNetUserRoles','org_unit','org_position','org_title','user_org_unit',
    'platform_tenant','ioc_permission_group','ioc_site','ioc_xa',
    'report_form','report_form_acl','report_form_phien_ban','report_han_nop','report_sheet',
    'report_row','report_cell','report_cell_change','report_chuoi_duyet',
    'audit_record','access_daily','background_job_run',
    'dl_don_vi','dl_chi_tieu','dl_gia_tri','dl_canh_bao','dl_bo'];
  -- Bảng điều hành được phép (loại asxh_* = dữ liệu cá nhân công dân, nhiem_vu_tep = tệp)
  dieu_hanh_open text[] := ARRAY['danh_muc','nhiem_vu','phan_anh'];
  -- Bảng chỉ cấp theo cột: bảng -> danh sách cột BỊ LOẠI
  restricted jsonb := '{
    "public.AspNetUsers": ["PasswordHash","SecurityStamp","ConcurrencyStamp","cccd_protected","PhoneNumber","Email","NormalizedEmail","avatar_url","cover_image_url","search_text"],
    "public.auth_session": ["refresh_hash","previous_refresh_hash","id_token_enc","idp_sub","idp_sid","user_agent","ip_address"]
  }';
  rk text;
BEGIN
  FOREACH s IN ARRAY open_schemas || engine_schemas || ARRAY['public','ioc_dieu_hanh'] LOOP
    EXECUTE format('GRANT USAGE ON SCHEMA %I TO dwh_reader', s);
  END LOOP;

  FOREACH s IN ARRAY open_schemas LOOP
    EXECUTE format('GRANT SELECT ON ALL TABLES IN SCHEMA %I TO dwh_reader', s);
  END LOOP;

  -- Engine kho: toàn bộ bảng, riêng report_version loại cột snapshot (bytea)
  FOREACH s IN ARRAY engine_schemas LOOP
    FOREACH t IN ARRAY ARRAY['report_form','report_sheet','report_row','report_cell','report_cell_change'] LOOP
      EXECUTE format('GRANT SELECT ON %I.%I TO dwh_reader', s, t);
    END LOOP;
    SELECT string_agg(quote_ident(column_name), ',') INTO cols FROM information_schema.columns
      WHERE table_schema = s AND table_name = 'report_version' AND column_name <> 'snapshot';
    EXECUTE format('GRANT SELECT (%s) ON %I.report_version TO dwh_reader', cols, s);
  END LOOP;

  FOREACH t IN ARRAY public_open LOOP
    EXECUTE format('GRANT SELECT ON public.%I TO dwh_reader', t);
  END LOOP;
  SELECT string_agg(quote_ident(column_name), ',') INTO cols FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'report_version' AND column_name <> 'snapshot';
  EXECUTE format('GRANT SELECT (%s) ON public.report_version TO dwh_reader', cols);

  FOREACH t IN ARRAY dieu_hanh_open LOOP
    EXECUTE format('GRANT SELECT ON ioc_dieu_hanh.%I TO dwh_reader', t);
  END LOOP;

  -- Cấp theo cột cho bảng nhạy cảm
  FOR rk IN SELECT jsonb_object_keys(restricted) LOOP
    SELECT string_agg(quote_ident(c.column_name), ',') INTO cols
      FROM information_schema.columns c
     WHERE c.table_schema = split_part(rk,'.',1) AND c.table_name = split_part(rk,'.',2)
       AND c.column_name NOT IN (SELECT jsonb_array_elements_text(restricted->rk));
    EXECUTE format('GRANT SELECT (%s) ON %I.%I TO dwh_reader', cols, split_part(rk,'.',1), split_part(rk,'.',2));
  END LOOP;
END $$;
