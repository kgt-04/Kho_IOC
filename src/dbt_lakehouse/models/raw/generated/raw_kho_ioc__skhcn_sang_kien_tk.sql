{{ config(alias='kho_ioc__skhcn_sang_kien_tk', post_hook="{{ reconcile(source('src_ioc__kho_ioc', 'skhcn_sang_kien_tk'), ['thu_tu']) }}") }}
{{ select_except(source('src_ioc__kho_ioc', 'skhcn_sang_kien_tk'), []) }}
