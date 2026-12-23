{{ config(alias='sdttgct__so_lieu_lich_su', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'so_lieu_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'so_lieu_lich_su'), []) }}
