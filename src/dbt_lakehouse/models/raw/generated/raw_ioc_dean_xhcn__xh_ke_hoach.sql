{{ config(alias='ioc_dean_xhcn__xh_ke_hoach', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_ke_hoach'), []) }}
