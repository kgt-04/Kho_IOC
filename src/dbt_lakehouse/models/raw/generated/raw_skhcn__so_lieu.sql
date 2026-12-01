{{ config(alias='skhcn__so_lieu', post_hook="{{ reconcile(source('src_ioc__skhcn', 'so_lieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__skhcn', 'so_lieu'), []) }}
