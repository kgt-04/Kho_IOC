{{ config(alias='public__report_han_nop', enabled=not (var('cdc_enabled', false) and 'report_han_nop' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_han_nop'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_han_nop'), []) }}
