{{ config(alias='public__platform_thong_bao', post_hook="{{ reconcile(source('src_ioc__public', 'platform_thong_bao'), ['ma']) }}") }}
{{ select_except(source('src_ioc__public', 'platform_thong_bao'), []) }}
