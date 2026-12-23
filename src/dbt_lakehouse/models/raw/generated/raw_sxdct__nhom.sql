{{ config(alias='sxdct__nhom', post_hook="{{ reconcile(source('src_ioc__sxdct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdct', 'nhom'), []) }}
