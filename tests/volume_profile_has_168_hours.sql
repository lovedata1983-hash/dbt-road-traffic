-- every segment has one value for each hour of the week
select dseg_id, count(*) as hours
from {{ ref('int_volumes_by_hour_of_week') }}
group by dseg_id
having count(*) <> 168 or count(distinct (iso_weekday, local_hour)) <> 168
