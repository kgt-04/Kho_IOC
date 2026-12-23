{{ config(alias='bqlkcnct__nhom', post_hook="{{ reconcile(source('src_ioc__bqlkcnct', 'nhom'), ['id']) }}") }}
{{ select_except(source('src_ioc__bqlkcnct', 'nhom'), []) }}
