{{ config(alias='stcct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__stcct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__stcct', 'ke_hoach'), []) }}
