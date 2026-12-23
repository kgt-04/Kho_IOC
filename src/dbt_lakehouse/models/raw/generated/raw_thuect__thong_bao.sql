{{ config(alias='thuect__thong_bao', post_hook="{{ reconcile(source('src_ioc__thuect', 'thong_bao'), ['id']) }}") }}
{{ select_except(source('src_ioc__thuect', 'thong_bao'), ['nguoi_gui', 'nguoi_gui_ten']) }}
