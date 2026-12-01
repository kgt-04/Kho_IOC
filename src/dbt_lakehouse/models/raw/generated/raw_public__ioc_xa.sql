{{ config(alias='public__ioc_xa', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_xa'), ['ma']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_xa'), []) }}
