with converted as (
  select
    h.*,
    (h.observed_at_utc at time zone 'UTC') at time zone s.time_zone as observed_at_local
  from {{ ref('stg_traffic__hourly_speeds') }} h
  join {{ ref('stg_traffic__segments') }} s using (dseg_id)
)
select
  dseg_id,
  observed_at_utc,
  cast(observed_at_local as date) as local_date,
  hour(observed_at_local) as local_hour,
  isodow(observed_at_local) as iso_weekday,
  harmonic_mph,
  median_mph,
  p85_mph,
  percentiles_mph,
  is_single_observation
from converted
