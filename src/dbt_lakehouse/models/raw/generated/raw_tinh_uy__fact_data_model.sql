{{ config(alias='tinh_uy__fact_data_model', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'fact_data_model'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'fact_data_model'), []) }}
