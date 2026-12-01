{{ config(alias='public__audit_record', post_hook="{{ reconcile(source('src_ioc__public', 'audit_record'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'audit_record'), []) }}
