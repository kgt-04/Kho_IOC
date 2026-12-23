{{ config(alias='nq57__de_an_nhiem_vu', post_hook="{{ reconcile(source('src_ioc__nq57', 'de_an_nhiem_vu'), ['de_an', 'ma']) }}") }}
{{ select_except(source('src_ioc__nq57', 'de_an_nhiem_vu'), []) }}
