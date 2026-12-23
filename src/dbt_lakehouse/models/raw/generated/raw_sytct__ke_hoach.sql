{{ config(alias='sytct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__sytct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__sytct', 'ke_hoach'), []) }}
