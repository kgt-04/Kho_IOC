{{ config(alias='public__report_canh_bao_cai_dat', enabled=not (var('cdc_enabled', false) and 'report_canh_bao_cai_dat' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_canh_bao_cai_dat'), ['kho']) }}") }}
{{ select_except(source('src_ioc__public', 'report_canh_bao_cai_dat'), []) }}
