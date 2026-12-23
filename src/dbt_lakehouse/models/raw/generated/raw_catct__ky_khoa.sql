{{ config(alias='catct__ky_khoa', post_hook="{{ reconcile(source('src_ioc__catct', 'ky_khoa'), ['ky_ma']) }}") }}
{{ select_except(source('src_ioc__catct', 'ky_khoa'), []) }}
