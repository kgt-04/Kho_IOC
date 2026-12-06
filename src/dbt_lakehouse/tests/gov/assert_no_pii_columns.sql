-- Governance: THẤT BẠI nếu bất kỳ cột nào trong sổ PII (seeds/gov/pii_register.csv) xuất hiện ở raw/silver/dwh/mart_*
select c.table_schema, c.table_name, c.column_name, p.ly_do
from {{ target.database }}.information_schema.columns c
join {{ ref('pii_register') }} p on lower(c.column_name) = lower(p.cot)
where c.table_schema in ('raw', 'silver', 'dwh') or c.table_schema like 'mart\_%' escape '\' or c.table_schema like 'audit\_mart\_%' escape '\'
