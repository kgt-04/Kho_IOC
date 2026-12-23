{{ config(alias='public__ioc_so_lieu_trang_lich_su', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_so_lieu_trang_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_so_lieu_trang_lich_su'), []) }}
