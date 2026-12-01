{{ config(alias='skhcn__nhom', post_hook="{{ reconcile(source('src_ioc__skhcn', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__skhcn', 'nhom'), []) }}
