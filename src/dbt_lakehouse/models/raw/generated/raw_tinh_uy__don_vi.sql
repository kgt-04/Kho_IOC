{{ config(alias='tinh_uy__don_vi', post_hook="{{ reconcile(source('src_ioc__tinh_uy', 'don_vi'), ['id']) }}") }}
{{ select_except(source('src_ioc__tinh_uy', 'don_vi'), []) }}
