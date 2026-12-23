{{ config(alias='stcct__han_nop', post_hook="{{ reconcile(source('src_ioc__stcct', 'han_nop'), ['loai_ky']) }}") }}
{{ select_except(source('src_ioc__stcct', 'han_nop'), []) }}
