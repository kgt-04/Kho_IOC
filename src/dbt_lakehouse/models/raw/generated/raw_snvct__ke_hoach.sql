{{ config(alias='snvct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__snvct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__snvct', 'ke_hoach'), []) }}
