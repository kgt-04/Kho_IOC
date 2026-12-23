{{ config(alias='ioc_dean_xhcn__de_an_phan_quyen', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'de_an_phan_quyen'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'de_an_phan_quyen'), []) }}
