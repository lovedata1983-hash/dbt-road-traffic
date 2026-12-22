"""Rebuild the two public files in data/public from their sources. You only need this for another state or year.

  python download.py              # Delaware
  python download.py MD 24        # another state: postal code and state FIPS code

Writes hpms_sections.csv.gz (HPMS 2024 sections with traffic, with the midpoint of each section) and fars_crashes.csv
(fatal crashes 2020 to 2024). The five FARS archives are about 170 MB and stay in data/raw.
"""
import csv
import gzip
import io
import math
import pathlib
import sys
import time
import zipfile

import requests

ROOT = pathlib.Path(__file__).parent
RAW, PUBLIC = ROOT / 'data' / 'raw', ROOT / 'data' / 'public'
HEADERS = {'User-Agent': 'dbt-road-traffic/0.1'}
HPMS_URL = 'https://geo.dot.gov/server/rest/services/Hosted/HPMS_FULL_{state}_2024/FeatureServer/0/query'
FARS_URL = 'https://static.nhtsa.gov/nhtsa/downloads/FARS/{year}/National/FARS{year}NationalCSV.zip'
HPMS_FIELDS = ['state_id', 'county_id', 'route_id', 'begin_point', 'end_point', 'sectionlength', 'f_system', 'facility_type', 'through_lanes', 'speed_limit', 'aadt', 'aadt_vd']
FARS_FIELDS = ['ST_CASE', 'STATE', 'COUNTY', 'YEAR', 'MONTH', 'DAY', 'DAY_WEEK', 'HOUR', 'FUNC_SYS', 'FATALS', 'LATITUDE', 'LONGITUD']


def post(url: str, data: dict, tries: int = 4) -> dict:
  for attempt in range(tries):
    try:
      r = requests.post(url, data=data, headers=HEADERS, timeout=300)
      r.raise_for_status()
      body = r.json()
      if 'error' in body:
        raise ValueError(body['error'])
      return body
    except (requests.RequestException, ValueError):
      if attempt == tries - 1:
        raise
      time.sleep(5 * (attempt + 1))
  raise RuntimeError('not reached')


def midpoint(geometry: dict) -> tuple[float, float]:
  """Point halfway along a line. Good to a few feet on lines this short."""
  lines = geometry['coordinates'] if geometry['type'] == 'MultiLineString' else [geometry['coordinates']]
  steps = [(a, b, math.hypot((b[0] - a[0]) * math.cos(math.radians(a[1])), b[1] - a[1])) for line in lines for a, b in zip(line, line[1:], strict=False)]
  half = sum(s[2] for s in steps) / 2
  for a, b, length in steps:
    if length and half <= length:
      t = half / length
      return a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])
    half -= length
  return lines[0][0][0], lines[0][0][1]


def hpms(state: str) -> None:
  url = HPMS_URL.format(state=state)
  ids = sorted(post(url, {'where': 'aadt>0', 'returnIdsOnly': 'true', 'f': 'json'})['objectIds'])
  rows = []
  for i in range(0, len(ids), 1000):
    body = post(url, {'objectIds': ','.join(map(str, ids[i:i + 1000])), 'outFields': ','.join(HPMS_FIELDS), 'outSR': 4326, 'f': 'geojson'})
    for f in body['features']:
      lon, lat = midpoint(f['geometry']) if f['geometry'] else (None, None)
      rows.append([f['properties'][k] for k in HPMS_FIELDS] + [round(lon, 6) if lon else None, round(lat, 6) if lat else None])
  if len(rows) != len(ids):
    raise RuntimeError(f'{len(rows)} sections for {len(ids)} ids')
  with gzip.open(PUBLIC / 'hpms_sections.csv.gz', 'wt', newline='', encoding='utf-8') as f:
    csv.writer(f).writerows([HPMS_FIELDS + ['mid_lon', 'mid_lat'], *rows])
  print(f'{len(rows):,} road sections')


def fars(state_fips: int) -> None:
  rows = []
  for year in range(2020, 2025):
    path = RAW / f'FARS{year}NationalCSV.zip'
    if not path.exists():
      r = requests.get(FARS_URL.format(year=year), headers=HEADERS, timeout=600)
      r.raise_for_status()
      path.write_bytes(r.content)
    with zipfile.ZipFile(path) as z:
      name = next(n for n in z.namelist() if n.lower().split('/')[-1] == 'accident.csv')
      # some street names in these files are not valid UTF-8
      for r in csv.DictReader(io.StringIO(z.read(name).decode('utf-8-sig', errors='replace'))):
        if int(r['STATE']) == state_fips:
          rows.append([r[k] for k in FARS_FIELDS])
  with (PUBLIC / 'fars_crashes.csv').open('w', newline='', encoding='utf-8') as f:
    csv.writer(f, lineterminator='\n').writerows([FARS_FIELDS, *rows])
  print(f'{len(rows):,} fatal crashes')


if __name__ == '__main__':
  code, fips = (sys.argv[1].upper(), int(sys.argv[2])) if len(sys.argv) == 3 else ('DE', 10)
  RAW.mkdir(parents=True, exist_ok=True)
  PUBLIC.mkdir(parents=True, exist_ok=True)
  hpms(code)
  fars(fips)
