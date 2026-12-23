{{ config(alias='kho_ioc__skhcn_ha_tang_buu_chinh_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_ha_tang_buu_chinh_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_ha_tang_buu_chinh_tk'), ['tong_so_diem_phuc_vu_buu_chinh_co_nguoi_phuc_vu']) }}
