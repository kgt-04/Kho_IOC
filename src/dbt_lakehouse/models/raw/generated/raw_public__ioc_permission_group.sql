{{ config(alias='public__ioc_permission_group', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_permission_group'), ['code']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_permission_group'), []) }}
