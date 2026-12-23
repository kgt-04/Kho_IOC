{{ config(alias='snvct__nhom', post_hook="{{ reconcile(source('src_ioc__snvct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvct', 'nhom'), []) }}
