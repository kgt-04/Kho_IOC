{{ config(alias='public__platform_tenant', post_hook="{{ reconcile(source('src_ioc__public', 'platform_tenant'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'platform_tenant'), []) }}
