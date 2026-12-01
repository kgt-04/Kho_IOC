{{ config(alias='ioc_dean_xhcn__xh_co_quan', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_co_quan'), ['ma']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_co_quan'), []) }}
