{{ config(alias='public__report_khao_sat_han_nop', enabled=not (var('cdc_enabled', false) and 'report_khao_sat_han_nop' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_khao_sat_han_nop'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_khao_sat_han_nop'), ['nguoi_tra_loi', 'nguoi_duyet', 'nguoi_nhap']) }}
