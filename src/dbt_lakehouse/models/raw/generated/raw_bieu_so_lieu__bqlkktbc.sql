{{ config(alias='bieu_so_lieu__bqlkktbc', post_hook="{{ reconcile(bieu_passthrough_from('bqlkktbc'), [], src_label='pg passthrough ioc_bqlkktbc_bieu') }}") }}
-- Unpivot toàn bộ biểu phẳng của kho, chạy trên Postgres nguồn (pass-through)
select *, current_timestamp as _loaded_at, '{{ invocation_id }}' as _run_id, 'snapshot' as _op
from {{ bieu_passthrough_from('bqlkktbc') }}
