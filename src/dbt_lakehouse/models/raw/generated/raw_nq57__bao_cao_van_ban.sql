{{ config(alias='nq57__bao_cao_van_ban', post_hook="{{ reconcile(source('src_ioc__nq57', 'bao_cao_van_ban'), ['van_ban', 'ky', 'don_vi']) }}") }}
{{ select_except(source('src_ioc__nq57', 'bao_cao_van_ban'), []) }}
