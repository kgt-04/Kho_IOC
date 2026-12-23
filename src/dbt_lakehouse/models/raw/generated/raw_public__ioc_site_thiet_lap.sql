{{ config(alias='public__ioc_site_thiet_lap', post_hook="{{ reconcile(source('src_ioc__public', 'ioc_site_thiet_lap'), ['slug']) }}") }}
{{ select_except(source('src_ioc__public', 'ioc_site_thiet_lap'), ['nguoi_co_cong_toan_xa', 'dinh_danh_toan_xa']) }}
