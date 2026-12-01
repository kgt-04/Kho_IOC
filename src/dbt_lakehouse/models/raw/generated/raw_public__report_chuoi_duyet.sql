{{ config(alias='public__report_chuoi_duyet', post_hook="{{ reconcile(source('src_ioc__public', 'report_chuoi_duyet'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_chuoi_duyet'), []) }}
