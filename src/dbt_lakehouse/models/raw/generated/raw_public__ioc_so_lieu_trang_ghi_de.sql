{{ config(alias='public__ioc_so_lieu_trang_ghi_de', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_so_lieu_trang_ghi_de'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_so_lieu_trang_ghi_de'), []) }}
