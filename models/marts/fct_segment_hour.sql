-- one row per segment and local hour with a speed. Vehicles are those of the same hour in a typical week
select
  s.dseg_id,
  x.observed_at_utc,
  x.local_date,
  x.local_hour,
  x.iso_weekday,
  s.region,
  s.street_name,
  s.road_class,
  s.h3_r9,
  s.h3_r7,
  s.length_miles,
  s.speed_limit_mph,
  x.harmonic_mph,
  x.median_mph,
  x.p85_mph,
  x.is_single_observation,
  x.harmonic_mph < {{ var('jam_ratio') }} * s.speed_limit_mph as is_jammed,
  -- each of the 19 percentiles stands for 5% of the vehicles. Null without percentiles or a verified limit
  case when s.speed_limit_mph is not null
    then len(list_filter(x.percentiles_mph, lambda p: p > s.speed_limit_mph)) * 0.05 end as over_limit_share,
  v.vehicles,
  v.volume_length_miles,
  v.vehicles * s.length_miles as vehicle_miles
from {{ ref('int_speeds_local_time') }} x
join {{ ref('stg_traffic__segments') }} s using (dseg_id)
left join {{ ref('int_volumes_by_hour_of_week') }} v
  on v.dseg_id = x.dseg_id and v.iso_weekday = x.iso_weekday and v.local_hour = x.local_hour
