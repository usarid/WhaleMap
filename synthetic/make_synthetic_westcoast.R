## make_synthetic_westcoast.R
## Synthetic West Coast survey data in WhaleMap's interim format.
## Run from the WhaleMap repo root:  Rscript synthetic/make_synthetic_westcoast.R
## (global.R also runs it automatically when synthetic/ENABLED exists)
## Writes data/interim/synth_{eff,obs}.rds, then run R/combine.R as usual.
## Region: CA Dungeness crab Zone 3 (Pigeon Point ~37.18N to Sonoma/Mendocino ~38.77N).
## ALL VALUES ARE FAKE. For software testing only.

set.seed(42)

# Species mix, roughly what central California sees in winter (Dec-Jan):
# gray whales migrating south close to shore, humpbacks lingering, fewer blue
# whales (mostly gone after fall), fin and minke year-round, transient killer
# whales, sperm whales offshore. Weights are illustrative, not survey statistics.
visual_species = c(gray = .32, humpback = .34, blue = .06, fin = .09,
                   minke = .08, killer = .07, sperm = .04)
aerial_species = c(gray = .45, humpback = .30, blue = .05, fin = .07,
                   minke = .05, killer = .05, sperm = .03)
# acoustic: blue/fin/humpback calls are routinely detected; gray rarely vocalize
acoustic_species = c(humpback = .40, fin = .32, blue = .18, killer = .07, sperm = .03)
pick = function(w, n) sample(names(w), n, TRUE, prob = w)
suppressPackageStartupMessages({library(dplyr); library(lubridate)})
dir.create('data/interim', recursive = TRUE, showWarnings = FALSE)

today = as.Date(Sys.time(), tz = 'UTC')
days  = today - 0:20

add_time_cols = function(d){
  d$date = as.Date(d$time); d$yday = yday(d$time); d$year = year(d$time); d
}

# random-walk transect between two points
transect = function(t0, lon0, lat0, lon1, lat1, n, step_s){
  f = seq(0, 1, length.out = n)
  data.frame(time = t0 + (0:(n-1))*step_s,
             lon = lon0 + f*(lon1-lon0) + cumsum(rnorm(n, 0, 0.0015)),
             lat = lat0 + f*(lat1-lat0) + cumsum(rnorm(n, 0, 0.0015)))
}

trk = list(); obs = list()

# 1) vessel line-transect survey every 3 days, Gulf of the Farallones
for(d in as.list(days[seq(1, length(days), by = 3)])){
  t0 = as.POSIXct(paste(d, '16:00:00'), tz = 'UTC')
  v = transect(t0, -122.55, 37.45, -123.05, 38.05, 480, 60)  # 8 h @ 1/min
  v$platform = 'vessel'; v$name = 'tmmc_synth_vessel'; v$speed = 4; v$altitude = 0
  v$id = paste(d, 'vessel', 'tmmc_synth_vessel', sep = '_'); v$source = 'WhaleMap'
  trk[[length(trk)+1]] = v
  k = sample(nrow(v), 6)
  obs[[length(obs)+1]] = data.frame(
    time = v$time[k], lon = v$lon[k], lat = v$lat[k],
    species = pick(visual_species, 6),
    score = sample(c('sighted','possibly sighted'), 6, TRUE, c(.8,.2)),
    number = sample(1:4, 6, TRUE), calves = 0,
    platform = 'vessel', name = v$name[1], id = v$id[1], source = 'WhaleMap')
}

# 2) aerial survey twice a week along the coast
for(d in as.list(days[seq(2, length(days), by = 4)])){
  t0 = as.POSIXct(paste(d, '18:00:00'), tz = 'UTC')
  p = transect(t0, -122.45, 37.20, -123.70, 38.75, 720, 10)  # 2 h @ 10 s
  p$platform = 'plane'; p$name = 'tmmc_synth_plane'; p$speed = 50; p$altitude = 300
  p$id = paste(d, 'plane', 'tmmc_synth_plane', sep = '_'); p$source = 'WhaleMap'
  trk[[length(trk)+1]] = p
  k = sample(nrow(p), 4)
  obs[[length(obs)+1]] = data.frame(
    time = p$time[k], lon = p$lon[k], lat = p$lat[k],
    species = pick(aerial_species, 4),
    score = 'sighted', number = sample(1:6, 4, TRUE), calves = 0,
    platform = 'plane', name = p$name[1], id = p$id[1], source = 'WhaleMap')
}

# 3) moored acoustic buoy off Bodega Head, hourly position, a few detections a day
b = data.frame(time = seq(as.POSIXct(min(days)), as.POSIXct(today) + 86399, by = 3600))
b$lon = -123.25; b$lat = 38.30
b$platform = 'buoy'; b$name = 'tmmc_synth_buoy'; b$speed = 0; b$altitude = 0
b$id = paste(min(days), 'buoy', 'tmmc_synth_buoy', sep = '_'); b$source = 'WhaleMap'
trk[[length(trk)+1]] = b
k = sample(nrow(b), 40)
obs[[length(obs)+1]] = data.frame(
  time = b$time[k], lon = b$lon[k], lat = b$lat[k],
  species = pick(acoustic_species, 40),
  score = sample(c('detected','possibly detected'), 40, TRUE, c(.6,.4)),
  number = NA, calves = NA,
  platform = 'buoy', name = b$name[1], id = b$id[1], source = 'WhaleMap')

trk = add_time_cols(bind_rows(trk))
obs = add_time_cols(bind_rows(obs))
saveRDS(trk, 'data/interim/synth_eff.rds')
saveRDS(obs, 'data/interim/synth_obs.rds')

# app also needs a password file (blank test passwords; NOT secrets)
dir.create('data/processed', recursive = TRUE, showWarnings = FALSE)
if(!file.exists('data/processed/password.rda')){
  password = 'local-admin'; test_password = 'local-test'
  save(password, test_password, file = 'data/processed/password.rda')
}
message('wrote ', nrow(trk), ' track points and ', nrow(obs), ' observations')
