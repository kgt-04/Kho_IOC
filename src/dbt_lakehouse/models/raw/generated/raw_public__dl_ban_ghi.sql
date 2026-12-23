{{ config(alias='public__dl_ban_ghi', post_hook="{{ reconcile(source('src_ioc__public', 'dl_ban_ghi'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'dl_ban_ghi'), []) }}
