{{ config(alias='nq57__lich_su', post_hook="{{ reconcile(source('src_ioc__nq57', 'lich_su'), ['don_vi', 'loai', 'id']) }}") }}
{{ select_except(source('src_ioc__nq57', 'lich_su'), []) }}
