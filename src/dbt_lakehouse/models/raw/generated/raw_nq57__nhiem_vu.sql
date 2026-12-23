{{ config(alias='nq57__nhiem_vu', post_hook="{{ reconcile(source('src_ioc__nq57', 'nhiem_vu'), ['ma']) }}") }}
{{ select_except(source('src_ioc__nq57', 'nhiem_vu'), []) }}
