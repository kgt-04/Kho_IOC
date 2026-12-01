{{ config(alias='public__report_han_nop', post_hook="{{ reconcile(source('src_ioc__public', 'report_han_nop'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_han_nop'), []) }}
