{{ config(alias='bqlkcnct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__bqlkcnct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnct', 'ke_hoach'), []) }}
