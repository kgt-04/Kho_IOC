{{ config(alias='tinh_uy__tu_phan_cong_lich_su', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'tu_phan_cong_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'tu_phan_cong_lich_su'), ['nguoi_duyet_id', 'nguoi_duyet', 'nguoi_giao_id', 'nguoi_giao']) }}
