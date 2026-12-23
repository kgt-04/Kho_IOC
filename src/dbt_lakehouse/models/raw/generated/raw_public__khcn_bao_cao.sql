{{ config(alias='public__khcn_bao_cao', post_hook="{{ reconcile(source('src_ioc__public', 'khcn_bao_cao'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'khcn_bao_cao'), []) }}
