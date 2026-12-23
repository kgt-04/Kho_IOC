{{ config(alias='public__ioc_site_screen', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_site_screen'), ['site_slug', 'screen_code']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_site_screen'), []) }}
