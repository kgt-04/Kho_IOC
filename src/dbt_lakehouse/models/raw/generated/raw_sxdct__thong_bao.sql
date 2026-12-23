{{ config(alias='sxdct__thong_bao', post_hook="{{ reconcile(source('src_ioc__sxdct', 'thong_bao'), ['id']) }}") }}
{{ select_except(source('src_ioc__sxdct', 'thong_bao'), ['nguoi_gui', 'nguoi_gui_ten']) }}
