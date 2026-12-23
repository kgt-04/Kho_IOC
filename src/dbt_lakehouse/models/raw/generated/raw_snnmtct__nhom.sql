{{ config(alias='snnmtct__nhom', post_hook="{{ reconcile(source('src_ioc__snnmtct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmtct', 'nhom'), []) }}
