{{ config(alias='ioc_dean_xhcn__xh_nhiem_vu', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_nhiem_vu'), ['ma']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_nhiem_vu'), []) }}
