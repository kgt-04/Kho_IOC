{{ config(alias='cap_tren__bai', post_hook="{{ reconcile(source('src_ioc__cap_tren', 'bai'), ['id']) }}") }}
{{ select_except(source('src_ioc__cap_tren', 'bai'), ['nguoi_sua_id', 'nguoi_sua', 'nguoi_trinh_id', 'nguoi_trinh', 'nguoi_duyet_id', 'nguoi_duyet', 'nguoi_nhap', 'nguoi_nhap_id']) }}
