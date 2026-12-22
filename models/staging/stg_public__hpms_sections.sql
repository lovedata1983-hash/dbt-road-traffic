select
  state_id || ':' || route_id || ':' || begin_point || ':' || end_point as section_id,
  state_id as state_fips,
  county_id as county_fips,
  route_id,
  f_system as road_class,
  facility_type,
  facility_type = 4 as is_ramp,
  sectionlength as length_miles,
  -- both directions together on a two-way road, so each section is used once
  aadt,
  year(cast(aadt_vd as date)) as aadt_year,
  aadt * sectionlength as vehicle_miles_per_day,
  speed_limit as speed_limit_mph,
  mid_lon as longitude,
  mid_lat as latitude,
  h3_latlng_to_cell_string(mid_lat, mid_lon, 7) as h3_r7
from {{ source('public', 'hpms_sections') }}
where facility_type in (1, 2, 4)
