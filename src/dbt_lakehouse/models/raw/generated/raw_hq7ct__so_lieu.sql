{{ config(alias='hq7ct__so_lieu', post_hook="{{ reconcile(source('src_ioc__hq7ct', 'so_lieu'), ['id']) }}") }}
{{ select_except(source('src_ioc__hq7ct', 'so_lieu'), ['nguoi_duyet_chon']) }}
