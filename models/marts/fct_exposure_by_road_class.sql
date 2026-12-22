with exposure as (
  select road_class, count(*) as sections, sum(length_miles) as road_miles, sum(vehicle_miles_per_day) as vehicle_miles_per_day
  from {{ ref('stg_public__hpms_sections') }}
  where not is_ramp
  group by road_class
),
crashes as (
  select road_class, count(*) as fatal_crashes, sum(deaths) as deaths
  from {{ ref('stg_public__fars_crashes') }}
  where road_class is not null
  group by road_class
)
select
  e.road_class,
  r.road_class_name,
  e.sections,
  e.road_miles,
  e.vehicle_miles_per_day,
  e.vehicle_miles_per_day / sum(e.vehicle_miles_per_day) over () as share_of_vehicle_miles,
  coalesce(c.fatal_crashes, 0) as fatal_crashes,
  coalesce(c.deaths, 0) as deaths,
  -- local roads have traffic for a part of the network only, so a rate would be too high
  case when e.road_class < 7
    then coalesce(c.fatal_crashes, 0) / (e.vehicle_miles_per_day * 365.25 * {{ var('crash_years') }} / 1e8) end as fatal_crashes_per_100m_vehicle_miles
from exposure e
left join crashes c using (road_class)
join {{ ref('road_classes') }} r using (road_class)
