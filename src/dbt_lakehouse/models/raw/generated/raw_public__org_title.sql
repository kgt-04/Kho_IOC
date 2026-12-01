{{ config(alias='public__org_title', post_hook="{{ reconcile(source('src_ioc__public', 'org_title'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'org_title'), []) }}
