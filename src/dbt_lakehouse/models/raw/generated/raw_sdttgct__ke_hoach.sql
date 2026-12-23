{{ config(alias='sdttgct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'ke_hoach'), []) }}
