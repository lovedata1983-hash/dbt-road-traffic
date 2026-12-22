-- the join to volumes must not add or drop hours
select a.n as readings, b.n as rows_in_fact
from (select count(*) as n from {{ ref('stg_traffic__hourly_speeds') }}) a,
     (select count(*) as n from {{ ref('fct_segment_hour') }}) b
where a.n <> b.n
