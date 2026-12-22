-- the 168 hours add up to seven average days. A shifted or cut array fails here
select v.dseg_id, any_value(v.aadt) as aadt, sum(h.vehicles) / 7 as from_hours
from {{ ref('stg_traffic__volumes') }} v
join {{ ref('int_volumes_by_hour_of_week') }} h using (dseg_id)
group by v.dseg_id
having abs(sum(h.vehicles) / 7 - any_value(v.aadt)) > 1 + 0.01 * any_value(v.aadt)
