{{ config(alias='nq57__cai_dat', post_hook="{{ reconcile(source('src_ioc__nq57', 'cai_dat'), ['khoa']) }}") }}
{{ select_except(source('src_ioc__nq57', 'cai_dat'), []) }}
