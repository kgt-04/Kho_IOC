{{ config(alias='bqlkcnct__han_nop', post_hook="{{ reconcile(source('src_ioc__bqlkcnct', 'han_nop'), ['loai_ky']) }}") }}
{{ select_except(source('src_ioc__bqlkcnct', 'han_nop'), []) }}
