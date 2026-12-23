{{ config(alias='stpct__so_lieu_lich_su', post_hook="{{ reconcile(source('src_ioc__stpct', 'so_lieu_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpct', 'so_lieu_lich_su'), []) }}
