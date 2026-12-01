{{ config(alias='public__org_unit', post_hook="{{ reconcile(source('src_ioc__public', 'org_unit'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'org_unit'), []) }}
