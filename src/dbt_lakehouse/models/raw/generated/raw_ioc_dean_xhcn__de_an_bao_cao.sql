{{ config(alias='ioc_dean_xhcn__de_an_bao_cao', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'de_an_bao_cao'), ['ma_nv']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'de_an_bao_cao'), []) }}
