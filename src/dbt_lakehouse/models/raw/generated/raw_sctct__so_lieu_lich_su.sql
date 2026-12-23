{{ config(alias='sctct__so_lieu_lich_su', post_hook="{{ reconcile(source('src_ioc__sctct', 'so_lieu_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctct', 'so_lieu_lich_su'), []) }}
