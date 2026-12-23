{{ config(alias='ioc_dean_xhcn__de_an_moc', post_hook="{{ reconcile(source('src_ioc__ioc_dean_xhcn', 'de_an_moc'), ['ma_nv', 'ma_moc']) }}") }}
{{ select_except(source('src_ioc__ioc_dean_xhcn', 'de_an_moc'), []) }}
