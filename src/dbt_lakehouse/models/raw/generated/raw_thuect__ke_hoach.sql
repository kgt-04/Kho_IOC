{{ config(alias='thuect__ke_hoach', post_hook="{{ reconcile(source('src_ioc__thuect', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'ke_hoach'), []) }}
