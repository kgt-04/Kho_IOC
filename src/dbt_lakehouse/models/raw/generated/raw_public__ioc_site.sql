{{ config(alias='public__ioc_site', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_site'), ['slug']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_site'), []) }}
