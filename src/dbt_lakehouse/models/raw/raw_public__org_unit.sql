select o.*, current_timestamp as _loaded_at, 'snapshot' as _op
from {{ source('src_ioc_public', 'org_unit') }} o
