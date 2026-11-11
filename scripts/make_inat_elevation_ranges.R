# Build a per-species table of elevational limits estimated from iNaturalist
# observations and save it to derived_data/inat_elevation_ranges.csv.
#
# Run from the project root:  Rscript scripts/make_inat_elevation_ranges.R
#
# Output columns (elevations in metres):
#   scientific_name
#   n_obs            number of observations with a non-missing elevation
#   min_elev,        most extreme observations (sensitive to single outliers)
#   max_elev
#   q025_elev,       2.5th / 97.5th percentiles
#   q975_elev
#   q05_elev,        5th / 95th percentiles
#   q95_elev
#   q005_elev,       0.5th / 99.5th percentiles
#   q995_elev
#
# Also writes derived_data/logs/inat_elevation_ranges_dropped.csv, listing the
# observations dropped per species and why.
#
# Quantiles are unreliable for species with few observations, so check n_obs
# before using them.

library(tidyverse)

input_file  <- "raw_data/anolis_inat_obs_cleaned.csv"
output_file <- "derived_data/inat_elevation_ranges.csv"
log_file    <- "derived_data/logs/inat_elevation_ranges_dropped.csv"

# Optional: drop observations whose positional accuracy (m) is worse than this.
# NULL keeps everything (the input is already capped at < 300 m).
max_positional_accuracy <- NULL

obs <- read_csv(input_file, show_col_types = FALSE,
                col_types = cols(field.sex = col_character()))

# each filter records what it drops, per species
dropped <- list()
drop_obs <- function(obs, keep, reason) {
  dropped[[reason]] <<- obs |>
    filter(!keep) |>
    count(scientific_name, name = "n_obs_dropped") |>
    mutate(reason = reason)
  obs[keep, ]
}

obs <- drop_obs(obs, obs$scientific_name != "Anolis",
                "identified to genus only")
obs <- drop_obs(obs, !is.na(obs$elevation), "missing elevation")
if (!is.null(max_positional_accuracy)) {
  obs <- drop_obs(obs, !is.na(obs$positional_accuracy) &
                    obs$positional_accuracy <= max_positional_accuracy,
                  "positional accuracy missing or too coarse")
}

ranges <- obs |>
  group_by(scientific_name) |>
  summarise(
    n_obs     = n(),
    min_elev  = min(elevation),
    max_elev  = max(elevation),
    q025_elev = quantile(elevation, 0.025, names = FALSE),
    q975_elev = quantile(elevation, 0.975, names = FALSE),
    q05_elev  = quantile(elevation, 0.05,  names = FALSE),
    q95_elev  = quantile(elevation, 0.95,  names = FALSE),
    q005_elev = quantile(elevation, 0.005, names = FALSE),
    q995_elev = quantile(elevation, 0.995, names = FALSE),
    .groups = "drop"
  ) |>
  mutate(across(starts_with("q"), \(x) round(x, 1))) |>
  arrange(scientific_name)

dir.create(dirname(output_file), showWarnings = FALSE, recursive = TRUE)
write_csv(ranges, output_file)

dir.create(dirname(log_file), showWarnings = FALSE, recursive = TRUE)
dropped <- bind_rows(dropped) |>
  mutate(species_lost = !scientific_name %in% ranges$scientific_name)
write_csv(dropped, log_file)

message("Wrote ", nrow(ranges), " species to ", output_file)
