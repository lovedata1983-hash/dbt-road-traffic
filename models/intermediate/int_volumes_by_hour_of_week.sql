-- one row per segment and hour of the week. The source array starts on Monday 00:00 local time
select
  dseg_id,
  slot // 24 + 1 as iso_weekday,
  slot % 24 as local_hour,
  vehicles,
  volume_length_miles
from (
  select dseg_id, volume_length_miles, unnest(aadt_by_day_hour) as vehicles, unnest(range(168)) as slot
  from {{ ref('stg_traffic__volumes') }}
)
