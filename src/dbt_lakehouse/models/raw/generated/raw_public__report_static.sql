{{ config(alias='public__report_static', enabled=not (var('cdc_enabled', false) and 'report_static' in var('cdc_tables', [])), post_hook="{{ reconcile(source('src_ioc__public', 'report_static'), ['key']) }}") }}
{{ select_except(source('src_ioc__public', 'report_static'), []) }}
