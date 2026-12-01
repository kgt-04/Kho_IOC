{{ config(alias='public__access_daily', post_hook="{{ reconcile(source('src_ioc__public', 'access_daily'), ['day', 'kind', 'key', 'metric']) }}") }}
{{ select_except(source('src_ioc__public', 'access_daily'), []) }}
