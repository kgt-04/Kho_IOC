{{ config(alias='skhcn__phan_cong', post_hook="{{ reconcile(source('src_ioc__skhcn', 'phan_cong'), ['id']) }}") }}
{{ select_except(source('src_ioc__skhcn', 'phan_cong'), []) }}
