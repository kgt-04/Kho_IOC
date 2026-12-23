{{ config(alias='kho_ioc__skhcn_thu_dien_tu_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_thu_dien_tu_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_thu_dien_tu_tk'), []) }}
