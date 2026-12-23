{{ config(alias='stpct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__stpct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__stpct', 'ke_hoach'), []) }}
