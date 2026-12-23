{{ config(alias='snnmtct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__snnmtct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__snnmtct', 'ke_hoach'), []) }}
