{{ config(alias='vpubct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__vpubct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__vpubct', 'ke_hoach'), []) }}
