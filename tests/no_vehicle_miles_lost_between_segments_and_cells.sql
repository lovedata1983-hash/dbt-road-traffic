select a.total as segments, b.total as cells
from (select sum(vehicle_miles) as total from {{ ref('fct_segment_hour') }}) a,
     (select sum(vehicle_miles) as total from {{ ref('fct_h3_hour') }}) b
where abs(a.total - b.total) > 1e-6 * a.total
