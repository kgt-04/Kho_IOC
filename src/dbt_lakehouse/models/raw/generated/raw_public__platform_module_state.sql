{{ config(alias='public__platform_module_state', post_hook="{{ reconcile(source('src_ioc__public', 'platform_module_state'), ['tenant_id']) }}") }}
{{ select_except(source('src_ioc__public', 'platform_module_state'), []) }}
