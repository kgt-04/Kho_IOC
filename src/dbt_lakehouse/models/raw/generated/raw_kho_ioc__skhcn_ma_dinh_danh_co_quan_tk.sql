{{ config(alias='kho_ioc__skhcn_ma_dinh_danh_co_quan_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_ma_dinh_danh_co_quan_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_ma_dinh_danh_co_quan_tk'), []) }}
