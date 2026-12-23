{{ config(alias='tkect__ke_hoach', post_hook="{{ reconcile(source('src_ioc__tkect', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__tkect', 'ke_hoach'), []) }}
