{{ config(alias='public__user_org_unit', post_hook="{{ reconcile(source('src_ioc__public', 'user_org_unit'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'user_org_unit'), []) }}
