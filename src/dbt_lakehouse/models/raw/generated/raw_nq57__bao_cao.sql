{{ config(alias='nq57__bao_cao', post_hook="{{ reconcile(source('src_ioc__nq57', 'bao_cao'), ['ky', 'don_vi']) }}") }}
{{ select_except(source('src_ioc__nq57', 'bao_cao'), []) }}
