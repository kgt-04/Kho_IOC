{{ config(alias='sdttgct__ky_khoa', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'ky_khoa'), ['ky_ma']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'ky_khoa'), []) }}
