{{ config(alias='skhcn__thong_bao_nguoi_nhan', post_hook="{{ reconcile(source('src_ioc__skhcn', 'thong_bao_nguoi_nhan'), ['id']) }}") }}
{{ select_except(source('src_ioc__skhcn', 'thong_bao_nguoi_nhan'), []) }}
