{{ config(alias='public__org_position', post_hook="{{ reconcile(source('src_ioc__public', 'org_position'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'org_position'), []) }}
