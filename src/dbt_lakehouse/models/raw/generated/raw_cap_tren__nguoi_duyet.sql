{{ config(alias='cap_tren__nguoi_duyet', post_hook="{{ reconcile(source('src_ioc__cap_tren', 'nguoi_duyet'), []) }}") }}
{{ select_except(source('src_ioc__cap_tren', 'nguoi_duyet'), ['user_name']) }}
