{{ config(alias='ioc_dean_xhcn__xh_bao_cao_lich_su', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_bao_cao_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_bao_cao_lich_su'), []) }}
