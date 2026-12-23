{{ config(alias='bqlkktct__nhom', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'nhom'), []) }}
