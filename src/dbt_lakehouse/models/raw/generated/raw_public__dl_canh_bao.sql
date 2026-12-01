{{ config(alias='public__dl_canh_bao', post_hook="{{ reconcile(source('src_ioc__public', 'dl_canh_bao'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_canh_bao'), []) }}
