select
  dseg_id,
  cast(observation_date as timestamp) + hour_utc * interval 1 hour as observed_at_utc,
  harmonic_speed_kph / 1.609344 as harmonic_mph,
  median_speed_kph / 1.609344 as median_mph,
  speed_percentiles_kph[17] / 1.609344 as p85_mph,
  list_transform(speed_percentiles_kph, lambda p: p / 1.609344) as percentiles_mph,
  -- no percentiles means that the hour rests on a single observation
  speed_percentiles_kph is null as is_single_observation
from {{ source('traffic', 'hourly_stats') }}
where harmonic_speed_kph > 0
