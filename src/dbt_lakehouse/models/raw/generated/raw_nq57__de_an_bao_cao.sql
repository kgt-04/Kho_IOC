{{ config(alias='nq57__de_an_bao_cao', post_hook="{{ reconcile(source('src_ioc__nq57', 'de_an_bao_cao'), ['de_an', 'ky', 'don_vi']) }}") }}
{{ select_except(source('src_ioc__nq57', 'de_an_bao_cao'), []) }}
