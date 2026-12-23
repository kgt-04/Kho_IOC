{{ config(alias='public__ttcntt_bao_cao', post_hook="{{ reconcile(source('src_ioc__public', 'ttcntt_bao_cao'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'ttcntt_bao_cao'), []) }}
