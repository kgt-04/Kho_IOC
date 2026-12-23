{{ config(alias='sgdct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__sgdct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__sgdct', 'ke_hoach'), []) }}
