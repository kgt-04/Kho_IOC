{{ config(alias='public__aspnetusers', post_hook="{{ reconcile(source('src_ioc__public', 'aspnetusers'), ['id']) }}") }}
{{ select_except(source('src_ioc__public', 'aspnetusers'), ['passwordhash', 'securitystamp', 'concurrencystamp', 'cccd_protected', 'phonenumber', 'email', 'normalizedemail', 'avatar_url', 'cover_image_url', 'search_text']) }}
