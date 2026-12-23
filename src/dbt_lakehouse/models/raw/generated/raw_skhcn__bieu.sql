{{ config(alias='skhcn__bieu', post_hook="{{ reconcile(source('src_ioc__skhcn', 'bieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__skhcn', 'bieu'), []) }}
