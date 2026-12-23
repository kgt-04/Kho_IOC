{{ config(alias='public__ioc_site_don_vi', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_site_don_vi'), ['site_slug', 'ma']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_site_don_vi'), []) }}
