{{ config(alias='nq57__nq35_nhiem_vu', post_hook="{{ reconcile(source('src_ioc__nq57', 'nq35_nhiem_vu'), ['de_an', 'ma', 'so_nganh']) }}") }}
{{ select_except(source('src_ioc__nq57', 'nq35_nhiem_vu'), []) }}
