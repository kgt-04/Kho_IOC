-- Thất bại nếu bất kỳ bảng raw/silver/gold nào chứa cột nhạy cảm (phòng thủ lớp cuối).
select table_schema, table_name, column_name
from information_schema.columns
where table_schema in ('raw', 'silver', 'gold')
  and lower(column_name) in ('passwordhash','securitystamp','cccd_protected','phonenumber','email','normalizedemail',
                             'refresh_hash','previous_refresh_hash','id_token_enc','snapshot')
