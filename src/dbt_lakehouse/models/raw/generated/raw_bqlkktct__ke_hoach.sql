{{ config(alias='bqlkktct__ke_hoach', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'ke_hoach'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'ke_hoach'), []) }}
