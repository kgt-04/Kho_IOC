{{ config(alias='sctct__nhom', post_hook="{{ reconcile(source('src_ioc__sctct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctct', 'nhom'), []) }}
