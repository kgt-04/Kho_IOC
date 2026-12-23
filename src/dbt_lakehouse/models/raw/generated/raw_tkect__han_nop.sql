{{ config(alias='tkect__han_nop', post_hook="{{ reconcile(source('src_ioc__tkect', 'han_nop'), ['loai_ky']) }}") }}
{{ select_except(source('src_ioc__tkect', 'han_nop'), []) }}
