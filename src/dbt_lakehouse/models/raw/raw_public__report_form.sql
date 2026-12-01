-- SPIKE: bản sao raw report_form + cột kỹ thuật theo quy ước (docs/naming-conventions-lakehouse.md)
select f.*, current_timestamp as _loaded_at, 'snapshot' as _op
from {{ source('src_ioc_public', 'report_form') }} f
