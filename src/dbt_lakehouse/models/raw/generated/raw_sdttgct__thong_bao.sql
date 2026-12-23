{{ config(alias='sdttgct__thong_bao', post_hook="{{ reconcile(source('src_ioc__sdttgct', 'thong_bao'), ['id']) }}") }}
{{ select_except(source('src_ioc__sdttgct', 'thong_bao'), ['nguoi_gui', 'nguoi_gui_ten']) }}
