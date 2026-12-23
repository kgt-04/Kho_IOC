{{ config(alias='public__report_chuoi_duyet', enabled=not (var('cdc_enabled', false) and 'report_chuoi_duyet' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_chuoi_duyet'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_chuoi_duyet'), []) }}
