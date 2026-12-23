{{ config(alias='tttct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__tttct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__tttct', 'ke_hoach'), []) }}
