{{ config(alias='public__dl_gia_tri', post_hook="{{ reconcile(source('src_ioc__public', 'dl_gia_tri'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_gia_tri'), []) }}
