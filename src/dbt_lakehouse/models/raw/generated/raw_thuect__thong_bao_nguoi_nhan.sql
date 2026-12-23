{{ config(alias='thuect__thong_bao_nguoi_nhan', post_hook="{{ reconcile(source('src_ioc__thuect', 'thong_bao_nguoi_nhan'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'thong_bao_nguoi_nhan'), []) }}
