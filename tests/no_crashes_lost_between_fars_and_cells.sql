-- every crash with a known position is in a cell, once
select a.crashes, b.crashes as in_cells
from (select count(*) as crashes from {{ ref('stg_public__fars_crashes') }} where latitude is not null) a,
     (select sum(fatal_crashes) as crashes from {{ ref('fct_h3_crash_rate') }}) b
where a.crashes <> b.crashes
