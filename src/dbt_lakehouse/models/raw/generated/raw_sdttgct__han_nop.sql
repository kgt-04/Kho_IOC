{{ config(alias='sdttgct__han_nop', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'han_nop'), ['loai_ky']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'han_nop'), []) }}
