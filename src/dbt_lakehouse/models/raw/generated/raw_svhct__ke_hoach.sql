{{ config(alias='svhct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__svhct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__svhct', 'ke_hoach'), []) }}
