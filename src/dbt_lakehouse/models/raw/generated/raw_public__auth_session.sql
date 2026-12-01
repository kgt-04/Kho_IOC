{{ config(alias='public__auth_session', post_hook="{{ reconcile(source('src_ioc__public', 'auth_session'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'auth_session'), ['refresh_hash', 'previous_refresh_hash', 'id_token_enc', 'idp_sub', 'idp_sid', 'user_agent', 'ip_address']) }}
