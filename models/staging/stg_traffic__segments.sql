select
  dseg_id,
  region,
  street_name,
  frc as road_class,
  bearing_deg,
  length_m / 1609.344 as length_miles,
  -- a limit that was not verified is not a safe base for speeding or jams
  case when has_verified_speed and speed_limit_kph > 0 then speed_limit_kph / 1.609344 end as speed_limit_mph,
  time_zone,
  h3_r9,
  h3_cell_to_parent(h3_r9, 7) as h3_r7
from {{ source('traffic', 'segments') }}
