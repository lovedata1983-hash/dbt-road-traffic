-- A join on the older segment_id finds a row for almost every segment, so key tests pass, but each segment gets the
-- traffic of another road. The length on both rows shows it: it has to agree within 1% for nearly all segments.
with segments as (
  select dseg_id, any_value(length_miles) as length_miles, any_value(volume_length_miles) as volume_length_miles
  from {{ ref('fct_segment_hour') }}
  where volume_length_miles is not null
  group by dseg_id
)
select count(*) as segments, avg(cast(abs(volume_length_miles - length_miles) <= 0.01 * length_miles as integer)) as agreement
from segments
having agreement < {{ var('min_length_agreement') }}
