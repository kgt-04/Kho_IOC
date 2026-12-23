{{ config(alias='thuect__so_lieu_lich_su', post_hook="{{ reconcile(source('src_ioc__thuect', 'so_lieu_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'so_lieu_lich_su'), []) }}
