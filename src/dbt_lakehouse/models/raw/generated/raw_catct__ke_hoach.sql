{{ config(alias='catct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__catct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__catct', 'ke_hoach'), []) }}
