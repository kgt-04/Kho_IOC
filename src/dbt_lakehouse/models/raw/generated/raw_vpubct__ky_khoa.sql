{{ config(alias='vpubct__ky_khoa', post_hook="{{ reconcile(source('src_ioc__vpubct', 'ky_khoa'), ['ky_ma']) }}") }}
{{ select_except(source('src_ioc__vpubct', 'ky_khoa'), []) }}
