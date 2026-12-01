{{ config(materialized='table') }}
{{ select_except(source('src_public', 'AspNetUsers'), ['PasswordHash', 'SecurityStamp', 'ConcurrencyStamp', 'cccd_protected', 'PhoneNumber', 'Email', 'NormalizedEmail', 'avatar_url', 'cover_image_url', 'search_text']) }}
