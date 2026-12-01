{{ config(alias='public__aspnetroles', post_hook="{{ reconcile(source('src_ioc__public', 'aspnetroles'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'aspnetroles'), ['concurrencystamp']) }}
