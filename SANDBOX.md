# West Coast sandbox

Branch `westcoast-sandbox` runs WhaleMap on **synthetic** (fake) West Coast data so it can be hosted and explored without any real survey data. Nothing here is real data.

## What this branch changes, on top of Anne Simonis's `west-coast-exploration`

- `R/functions.R`: `qc_latlon()` accepted only longitudes east of -95, which silently discarded every Pacific point. Now -180.
- `R/map_tss.R`: restores the `st_read()` of the US shipping lanes that the `rgdal` -> `sf` migration dropped.
- `R/combine.R`, `ui.R`: adds gray, minke, killer and sperm whales to the species list.
- `global.R`: when `synthetic/ENABLED` exists, builds synthetic data at startup if it is missing or over a day old, and defaults the species filter to West Coast species. Delete `synthetic/ENABLED` to run on real data.
- `.Rprofile`: skips renv activation on Posit Connect (`R_CONFIG_ACTIVE=rsconnect`).
- `manifest.json`: package list for Posit Connect, generated from `renv.lock` by `synthetic/write_manifest.py`.

## Synthetic data

`synthetic/make_synthetic_westcoast.R` writes WhaleMap's interim format for California Dungeness crab Zone 3 (Pigeon Point to the Sonoma/Mendocino line): a vessel transect every 3 days, an aerial survey twice a week, and a moored acoustic buoy off Bodega Head, about 7,500 track points and 100 observations over 3 weeks, with a winter central-California species mix (gray, humpback, blue, fin, minke, killer and sperm whales). `R/combine.R` then builds `data/processed/`. The app password is a placeholder (`local-admin`), not a secret.

## Run locally

```
R_PROFILE_USER=/dev/null Rscript -e 'shiny::runApp(".", port = 3838, host = "127.0.0.1")'
```

Do not run the `Makefile` or `src/*.sh`: they are the production pipeline for whalemap.org.

## Deploy to Posit Connect Cloud

1. Sign in at https://connect.posit.cloud with GitHub and allow it access to this repository.
2. Publish -> Shiny -> pick this repo, branch `westcoast-sandbox`, primary file `server.R` (or `ui.R`).
3. After changing files or `renv.lock`, rerun `python3 synthetic/write_manifest.py` and commit `manifest.json`.
