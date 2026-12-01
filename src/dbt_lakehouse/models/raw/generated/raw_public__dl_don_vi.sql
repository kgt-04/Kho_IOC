{{ config(alias='public__dl_don_vi', post_hook="{{ reconcile(source('src_ioc__public', 'dl_don_vi'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_don_vi'), []) }}
