{{ config(alias='nq57__ket_qua_san', post_hook="{{ reconcile(source('src_ioc__nq57', 'ket_qua_san'), ['don_vi', 'ma']) }}") }}
{{ select_except(source('src_ioc__nq57', 'ket_qua_san'), []) }}
