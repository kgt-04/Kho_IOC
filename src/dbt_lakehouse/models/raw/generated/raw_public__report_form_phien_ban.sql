{{ config(alias='public__report_form_phien_ban', post_hook="{{ reconcile(source('src_ioc__public', 'report_form_phien_ban'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'report_form_phien_ban'), []) }}
