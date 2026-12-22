-- one row per H3 cell (resolution 7, about 2 square miles) with traffic or a fatal crash
with exposure as (
  select h3_r7, sum(length_miles) as road_miles, sum(vehicle_miles_per_day) as vehicle_miles_per_day
  from {{ ref('stg_public__hpms_sections') }}
  where h3_r7 is not null
  group by h3_r7
),
crashes as (
  select h3_r7, count(*) as fatal_crashes, sum(deaths) as deaths
  from {{ ref('stg_public__fars_crashes') }}
  where h3_r7 is not null
  group by h3_r7
)
select
  h3_r7,
  h3_cell_to_lat(h3_r7) as latitude,
  h3_cell_to_lng(h3_r7) as longitude,
  coalesce(e.road_miles, 0) as road_miles,
  coalesce(e.vehicle_miles_per_day, 0) as vehicle_miles_per_day,
  coalesce(c.fatal_crashes, 0) as fatal_crashes,
  coalesce(c.deaths, 0) as deaths,
  case when e.vehicle_miles_per_day >= {{ var('min_vehicle_miles_per_day') }}
    then coalesce(c.fatal_crashes, 0) / (e.vehicle_miles_per_day * 365.25 * {{ var('crash_years') }} / 1e8) end as fatal_crashes_per_100m_vehicle_miles
from exposure e
full join crashes c using (h3_r7)
