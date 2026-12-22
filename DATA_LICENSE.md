# Data licenses

The code in this repository is under the Apache License 2.0 (see `LICENSE`).

- `data/public/hpms_sections.csv.gz`: road sections with traffic in Delaware from HPMS 2024, Federal Highway Administration, read from the public service `HPMS_FULL_DE_2024`. The midpoint of each section was added. The volumes are prepared by the state.
- `data/public/fars_crashes.csv`: fatal crashes in Delaware from 2020 to 2024 from the Fatality Analysis Reporting System, National Highway Traffic Safety Administration. Twelve columns, values unchanged.
- `results/`: computed from these two files.
- `data/synthetic/`: invented roads, speeds and volumes, made with a script. They say nothing about a real road.

US federal government data is not under copyright in the United States. Please name the agency when you share the files. This repository has no TomTom data.
