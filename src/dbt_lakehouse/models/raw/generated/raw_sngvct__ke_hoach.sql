{{ config(alias='sngvct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__sngvct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__sngvct', 'ke_hoach'), []) }}
