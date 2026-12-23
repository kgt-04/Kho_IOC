{{ config(alias='nq57__van_ban_nhiem_vu', post_hook="{{ reconcile(source('src_ioc__nq57', 'van_ban_nhiem_vu'), ['van_ban', 'ma']) }}") }}
{{ select_except(source('src_ioc__nq57', 'van_ban_nhiem_vu'), []) }}
