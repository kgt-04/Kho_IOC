{{ config(alias='kho_ioc__skhcn_nhan_luc_cntt', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_nhan_luc_cntt'), ['nam']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_nhan_luc_cntt'), []) }}
