{{ config(alias='sxdct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__sxdct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdct', 'ke_hoach'), []) }}
