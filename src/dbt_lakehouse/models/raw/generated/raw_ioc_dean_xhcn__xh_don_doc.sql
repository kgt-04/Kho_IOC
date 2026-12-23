{{ config(alias='ioc_dean_xhcn__xh_don_doc', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'xh_don_doc'), ['id']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'xh_don_doc'), []) }}
