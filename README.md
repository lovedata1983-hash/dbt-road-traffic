# dbt models for road traffic data: segment-hour, H3 and crash rate tables with DuckDB

This dbt project turns road traffic data into tested tables for analysis: one row per road segment and hour, one row per H3 cell and hour, exposure per road class and fatal crash rates per H3 cell. It runs on your laptop with dbt-duckdb in a few seconds. The data is in the repository, so there is nothing to download.

```bash
git clone https://github.com/lovedata1983-hash/dbt-road-traffic.git && cd dbt-road-traffic
pip install -r requirements.txt
dbt build --profiles-dir .
```

The last run built 11 models and one seed and passed 43 data tests and 2 unit tests. The first run also fetches the free H3 extension of DuckDB.

## Who is this for?

Analytics and data engineers who model road traffic data in dbt and want tests that fit this kind of data. Use it to:

- Build segment-hour and H3-hour tables from raw speeds and volumes
- Compute exposure and crash rates per area
- Copy the data tests into your own project

## What tables do I get?

| Model | One row per | Source |
|:--|:--|:--|
| `fct_segment_hour` | Road segment and hour: speed, jam flag, share over the limit, vehicles, vehicle-miles | Synthetic |
| `fct_h3_hour` | H3 cell (resolution 9) and local hour, weighted by traffic | Synthetic |
| `fct_exposure_by_road_class` | Road class: miles, vehicle-miles a day, fatal crashes and crash rate | Public, Delaware |
| `fct_h3_crash_rate` | H3 cell (resolution 7, about 2 square miles): vehicle-miles a day, fatal crashes and crash rate | Public, Delaware |

The public data is real: HPMS 2024 traffic volumes from the Federal Highway Administration and FARS fatal crashes from 2020 to 2024 from the National Highway Traffic Safety Administration. No free public source has hourly speeds for every road. The segment-hour models therefore run on **synthetic** tables with made-up roads and speeds. They show how the models work and nothing about traffic.

## Results on the public data

Delaware, from `results/exposure_by_road_class.csv`. Traffic on ramps is left out. Crashes on ramps are still in the crash counts, because the crash file in this repository does not mark them:

| Road class | Road miles with a count | Vehicle-miles a day | Fatal crashes, 5 years | Per 100 million vehicle-miles |
|:--|--:|--:|--:|--:|
| Interstate | 41 | 3,964,380 | 51 | 0.70 |
| Other freeway | 69 | 3,544,791 | 30 | 0.46 |
| Other principal arterial | 335 | 7,831,300 | 216 | 1.51 |
| Minor arterial | 315 | 3,516,547 | 103 | 1.60 |
| Major collector | 776 | 3,503,068 | 126 | 1.97 |
| Minor collector | 320 | 632,448 | 30 | 2.60 |
| Local | 2,064 | 1,697,927 | 69 | |

Freeways carry 30% of the traffic and have the lowest rates. Local roads get no rate, because many of them have no traffic count and the rate would be too high.

## How do I model hourly speeds and volumes in dbt?

Four decisions do most of the work:

1. **Convert the hour before anything else.** The source has UTC dates and hours. `int_speeds_local_time` converts them with the time zone of each segment. A unit test checks that 3 am UTC on a Tuesday lands on Monday evening in Los Angeles and Chicago.
2. **Turn the weekly array into rows once.** Volumes come as 168 values per segment. `int_volumes_by_hour_of_week` unnests them. Two tests check that each segment has all 168 hours and that they add up to the daily average.
3. **Use a speed limit only when it is verified.** The staging model sets other limits to null, so jam flags and speeding shares stay null instead of wrong.
4. **Weight by traffic when you go from segments to cells.** Each share in `fct_h3_hour` has its own base, so segments without a limit don't count as roads without speeding.

## Which tests catch real mistakes?

We broke the project on purpose to see what happens:

| Change | What dbt reports |
|:--|:--|
| Remove the filter on one volume year | `unique_stg_traffic__volumes_dseg_id` fails with 180 rows. The 18 models and tests behind it are skipped |
| Give volumes an id that no segment has | The `relationships` test fails with 197 rows |
| Match volumes to the older `segment_id` of the segments | Only `volumes_belong_to_the_same_segment` fails. All key tests pass |

The last one is the mistake to watch for. The older ids also exist as current ids of other roads in the synthetic tables, so each segment silently gets the traffic of another road. The test compares the segment length on both rows.

Other tests check that the join to volumes adds no rows, that cells and segments hold the same vehicle-miles and that each crash with a known position is in one cell.

## Run it on your own data

**Another state.** `python download.py MD 24` fetches HPMS and FARS for Maryland (postal code and FIPS code). It downloads about 170 MB of crash files on the first run. Then run `dbt build --profiles-dir .` again.

**Real hourly data.** Put `segments.parquet`, `hourly_stats.parquet` and `aadt_segments.parquet` in a folder and point the project at it:

```bash
dbt build --profiles-dir . --vars '{traffic_data: path/to/folder}'
```

The three tables have the column names of TomTom's free [Traffic Stats](https://marketplace.databricks.com/details/2fef5730-7ec7-498f-bd46-e53d5eb61e53/TomTom_Traffic-Stats) and [Traffic Volumes](https://marketplace.databricks.com/details/402bfd69-8015-4d8b-8420-a1856792f9a1/TomTom_Traffic-Volumes) samples on Databricks Marketplace, as described in TomTom's [notebooks](https://github.com/tomtom-international/tomtom-data-examples). Your copy of a sample falls under the terms of its listing.

| Variable | Default | Meaning |
|:--|--:|:--|
| `volume_vintage` | 2025 | Year of the volume estimates |
| `jam_ratio` | 0.6 | An hour is jammed under this share of the speed limit |
| `min_length_agreement` | 0.9 | Lowest share of segments whose length agrees within 1% in the speed and the volume table |
| `crash_years` | 5 | Years in the crash file |
| `min_vehicle_miles_per_day` | 1000 | Cells with less traffic get no crash rate |

## Limits

- HPMS has no count for 39% of its road sections in Delaware. Crashes on those roads have no matching traffic, so rates are too high where local roads dominate.
- Some counts are old. The oldest in this file is from 2000. `aadt_year` in the staging model shows the year.
- A section belongs to the cell of its midpoint. The median section is 0.1 miles and 99% are 0.11 miles or less, so few cross a cell border by much.
- Most cells have no fatal crash in five years. A rate for one cell is a weak number. Compare groups of cells.
- Ramp crashes count while ramp traffic does not, so a road class that holds ramp crashes has a rate that is somewhat too high.
- The rates use the traffic of 2024 for all five years. NHTSA can still revise the crash file of 2024.

The code is under the Apache License 2.0. For the data see [DATA_LICENSE.md](DATA_LICENSE.md).

## Documentation and related resources

- [dbt-duckdb](https://github.com/duckdb/dbt-duckdb)
- [HPMS, federal road volumes and how they are collected](https://www.fhwa.dot.gov/policyinformation/hpms.cfm)
- [FARS, the federal record of fatal crashes](https://www.nhtsa.gov/research-data/fatality-analysis-reporting-system-fars)
- [TomTom Traffic Stats data schema](https://docs.tomtom.com/traffic-stats/documentation/batch/data-schema?utm_source=github&utm_medium=referral&utm_content=dbt-road-traffic)
- [TomTom example notebooks for traffic and map data](https://github.com/tomtom-international/tomtom-data-examples)
- [awesome-traffic-data: where to get traffic, crash and flow data](https://github.com/lovedata1983-hash/awesome-traffic-data)
- [traffic-data-schemas: keys, joins and known traps of 13 road and traffic tables](https://github.com/lovedata1983-hash/traffic-data-schemas)
- [databricks-traffic-starter: free traffic samples as Delta tables, with a bundle and jobs](https://github.com/lovedata1983-hash/databricks-traffic-starter)
