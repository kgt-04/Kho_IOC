{{ config(alias='sngvct__ky_khoa', post_hook="{{ reconcile(source('src_ioc__sngvct', 'ky_khoa'), ['ky_ma']) }}") }}
{{ select_except(source('src_ioc__sngvct', 'ky_khoa'), []) }}
