{{ config(alias='cap_tren__tep', post_hook="{{ reconcile(source('src_ioc__cap_tren', 'tep'), ['id']) }}") }}
{{ select_except(source('src_ioc__cap_tren', 'tep'), ['nguoi_tai_id', 'nguoi_tai']) }}
