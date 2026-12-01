{{ config(alias='ioc_dean_xhcn__xh_ky', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_ky'), ['ma']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_ky'), []) }}
