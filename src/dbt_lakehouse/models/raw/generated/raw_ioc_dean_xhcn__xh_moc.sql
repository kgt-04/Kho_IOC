{{ config(alias='ioc_dean_xhcn__xh_moc', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_moc'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_moc'), []) }}
