{{ config(alias='nq57__van_ban', post_hook="{{ reconcile(source('src_ioc__nq57', 'van_ban'), ['id']) }}") }}
{{ select_except(source('src_ioc__nq57', 'van_ban'), []) }}
