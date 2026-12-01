{{ config(alias='public__aspnetuserroles', post_hook="{{ reconcile(source('src_ioc__public', 'aspnetuserroles'), ['userid', 'roleid']) }}") }}
{{ select_except(source('src_ioc__public', 'aspnetuserroles'), []) }}
