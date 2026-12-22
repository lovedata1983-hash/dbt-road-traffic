"""Write the result tables in results/ from road_traffic.duckdb. Run dbt build first."""
import pathlib

import duckdb

ROOT = pathlib.Path(__file__).parent
QUERIES = {
  'exposure_by_road_class.csv': 'SELECT * REPLACE (round(road_miles, 1) AS road_miles, round(vehicle_miles_per_day) AS vehicle_miles_per_day, round(share_of_vehicle_miles, 4) AS share_of_vehicle_miles, round(fatal_crashes_per_100m_vehicle_miles, 2) AS fatal_crashes_per_100m_vehicle_miles) FROM fct_exposure_by_road_class ORDER BY road_class',
  'h3_crash_rate.csv': 'SELECT * REPLACE (round(latitude, 5) AS latitude, round(longitude, 5) AS longitude, round(road_miles, 2) AS road_miles, round(vehicle_miles_per_day) AS vehicle_miles_per_day, round(fatal_crashes_per_100m_vehicle_miles, 2) AS fatal_crashes_per_100m_vehicle_miles) FROM fct_h3_crash_rate ORDER BY fatal_crashes DESC, vehicle_miles_per_day DESC, h3_r7',
}

if __name__ == '__main__':
  (ROOT / 'results').mkdir(exist_ok=True)
  with duckdb.connect(str(ROOT / 'road_traffic.duckdb'), read_only=True) as con:
    for name, sql in QUERIES.items():
      con.execute(f"COPY ({sql}) TO '{(ROOT / 'results' / name).as_posix()}' (HEADER)")
      print(name)
