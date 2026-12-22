-- one row per H3 cell (resolution 9) and local hour. Each share is weighted by vehicle-miles and has its own base
select
  h3_r9,
  h3_r7,
  region,
  local_date,
  local_hour,
  count(*) as segments_with_speed,
  sum(length_miles) as directional_miles,
  -- total length over total travel time, so a slow segment counts for the time it costs
  sum(length_miles) / sum(length_miles / harmonic_mph) as space_mean_mph,
  sum(vehicle_miles) as vehicle_miles,
  sum(vehicle_miles * cast(is_jammed as integer)) / nullif(sum(vehicle_miles) filter (where is_jammed is not null), 0) as jammed_share,
  sum(vehicle_miles * over_limit_share) / nullif(sum(vehicle_miles) filter (where over_limit_share is not null), 0) as over_limit_share
from {{ ref('fct_segment_hour') }}
group by all
