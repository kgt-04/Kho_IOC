{{ config(alias='thuect__ke_hoach_lich_su', post_hook="{{ reconcile(source('src_ioc__thuect', 'ke_hoach_lich_su'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'ke_hoach_lich_su'), []) }}
