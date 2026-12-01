{{ config(materialized='table') }}
{{ select_except(source('src_public', 'auth_session'), ['refresh_hash', 'previous_refresh_hash', 'id_token_enc', 'idp_sub', 'idp_sid', 'user_agent', 'ip_address']) }}
