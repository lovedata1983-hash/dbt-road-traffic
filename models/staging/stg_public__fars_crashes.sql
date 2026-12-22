select
  -- case numbers start again every year
  "YEAR" || '-' || "ST_CASE" as crash_id,
  "YEAR" as crash_year,
  "STATE" as state_fips,
  "COUNTY" as county_fips,
  make_date("YEAR", "MONTH", "DAY") as crash_date,
  -- 99 is the code for an unknown hour
  case when "HOUR" between 0 and 23 then "HOUR" end as crash_hour,
  case when "FUNC_SYS" between 1 and 7 then "FUNC_SYS" end as road_class,
  "FATALS" as deaths,
  -- 77.7777, 88.8888 and 99.9999 are codes for an unknown position
  case when "LATITUDE" < 73 then "LATITUDE" end as latitude,
  case when "LATITUDE" < 73 then "LONGITUD" end as longitude,
  case when "LATITUDE" < 73 then h3_latlng_to_cell_string("LATITUDE", "LONGITUD", 7) end as h3_r7
from {{ source('public', 'fars_crashes') }}
