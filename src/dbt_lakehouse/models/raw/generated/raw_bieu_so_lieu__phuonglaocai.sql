{{ config(alias='bieu_so_lieu__phuonglaocai', post_hook="{{ reconcile(bieu_passthrough_from('phuonglaocai'), [], src_label='pg passthrough ioc_phuonglaocai_bieu') }}") }}
-- Unpivot toàn bộ biểu phẳng của kho, chạy trên Postgres nguồn (pass-through)
select *, current_timestamp as _loaded_at, '{{ invocation_id }}' as _run_id, 'snapshot' as _op
from {{ bieu_passthrough_from('phuonglaocai') }}
