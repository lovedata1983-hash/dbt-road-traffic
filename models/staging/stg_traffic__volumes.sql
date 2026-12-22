select
  -- matches dseg_id of the segments, not their older segment_id
  segment_id as dseg_id,
  vintage_year,
  -- length on the volume row itself, to check after the join that both rows describe the same road
  length_m / 1609.344 as volume_length_miles,
  aadt,
  aadt_by_day_hour
from {{ source('traffic', 'aadt_segments') }}
where vintage_year = {{ var('volume_vintage') }}
