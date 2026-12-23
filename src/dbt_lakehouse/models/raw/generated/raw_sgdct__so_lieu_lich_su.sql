{{ config(alias='sgdct__so_lieu_lich_su', post_hook="{{ reconcile(source('src_ioc__sgdct', 'so_lieu_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdct', 'so_lieu_lich_su'), []) }}
