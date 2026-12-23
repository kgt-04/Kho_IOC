{{ config(alias='svhct__han_nop', post_hook="{{ reconcile(source('src_ioc__svhct', 'han_nop'), ['loai_ky']) }}") }}
{{ select_except(source('src_ioc__svhct', 'han_nop'), []) }}
