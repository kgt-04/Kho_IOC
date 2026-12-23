{{ config(alias='bqlkktct__fact_data_model', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'fact_data_model'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'fact_data_model'), ['nguoi_nhap', 'nguoi_nhap_tai_khoan', 'nguoi_phu_trach_duyet', 'nguoi_phu_trach_duyet_tai_khoan', 'nguoi_duyet']) }}
