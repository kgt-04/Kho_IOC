{{ config(alias='stcct__nhom', post_hook="{{ reconcile(source('src_ioc__stcct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__stcct', 'nhom'), []) }}
