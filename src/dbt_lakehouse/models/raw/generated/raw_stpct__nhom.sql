{{ config(alias='stpct__nhom', post_hook="{{ reconcile(source('src_ioc__stpct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpct', 'nhom'), []) }}
