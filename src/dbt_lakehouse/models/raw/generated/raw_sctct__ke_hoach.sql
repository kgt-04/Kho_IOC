{{ config(alias='sctct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__sctct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__sctct', 'ke_hoach'), []) }}
