{{ config(alias='public__ioc_site_don_vi_gan', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_site_don_vi_gan'), ['site_slug', 'kind', 'key']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_site_don_vi_gan'), []) }}
