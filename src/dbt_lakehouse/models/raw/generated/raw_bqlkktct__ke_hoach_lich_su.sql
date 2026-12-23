{{ config(alias='bqlkktct__ke_hoach_lich_su', post_hook="{{ reconcile(source('src_ioc__bqlkktct', 'ke_hoach_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkktct', 'ke_hoach_lich_su'), []) }}
