{{ config(alias='stcct__so_lieu', post_hook="{{ reconcile(source('src_ioc__stcct', 'so_lieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__stcct', 'so_lieu'), ['nguoi_duyet_chon']) }}
