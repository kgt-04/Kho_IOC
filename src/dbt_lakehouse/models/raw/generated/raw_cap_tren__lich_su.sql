{{ config(alias='cap_tren__lich_su', post_hook="{{ reconcile(source('src_ioc__cap_tren', 'lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__cap_tren', 'lich_su'), ['nguoi_id']) }}
