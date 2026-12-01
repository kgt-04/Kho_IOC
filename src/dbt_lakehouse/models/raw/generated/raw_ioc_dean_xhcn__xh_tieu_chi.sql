{{ config(alias='ioc_dean_xhcn__xh_tieu_chi', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_tieu_chi'), ['tt']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_tieu_chi'), []) }}
