# Summarise the WorldClim 2.1 temperature BIO variables (BIO1-BIO11) within the
# range of each Anolis species, with the range restricted (or not) by
# elevational limits from different sources.
#
# A 2.5' cell belongs to a range if its centre falls inside the (water-free)
# range polygon. Within each range, cells are kept when their mean elevation
# lies within the limits of the source:
#
#   none           no elevational restriction (whole range)
#   squambase      SquamBase minimum / maximum elevation
#   inat_min_max   lowest / highest iNaturalist observation
#   inat_99        0.5th / 99.5th percentiles of iNaturalist observations
#   inat_95        2.5th / 97.5th percentiles
#   inat_90        5th / 95th percentiles
#
# Run from the project root, after scripts/make_anolis_ranges.R and
# scripts/make_inat_elevation_ranges.R:
#   Rscript scripts/make_anolis_climate_summaries.R
#
# Output: derived_data/anolis_bio_temperature_summaries.csv, long format with
# one row per species x elev_limit_source x bio_var:
#   binomial, TaxonID
#   elev_limit_source
#   elev_min, elev_max   limits used, in m (after the corrections below;
#                        NA for "none")
#   n_cells              cells summarised; 0 = limits exist but no cell of the
#                        range falls within them; NA = species has no limits
#                        from this source
#   bio_var              bio1 ... bio11
#   mean, min, max, sd   across cells (NA when n_cells is 0 or NA; sd is NA
#                        when n_cells is 1)
#
# BIO units: degC, except bio3 (isothermality, %) and bio4 (SD x 100).
#
# Also writes derived_data/logs/climate_summaries_dropped.csv, listing species
# with limits that have no range, and species x source combinations with no
# cell within the limits.

library(terra)
library(tidyverse)

source("scripts/paths.R")   # squam_file, elev_file, bio_dir
ranges_file <- "derived_data/anolis_ranges.gpkg"
inat_file   <- "derived_data/inat_elevation_ranges.csv"
output_file <- "derived_data/anolis_bio_temperature_summaries.csv"
log_file    <- "derived_data/logs/climate_summaries_dropped.csv"

# iNat limit sources: name = c(lower column, upper column) in inat_file
inat_sources <- list(
  inat_min_max = c("min_elev",  "max_elev"),
  inat_99      = c("q005_elev", "q995_elev"),
  inat_95      = c("q025_elev", "q975_elev"),
  inat_90      = c("q05_elev",  "q95_elev")
)

# corrections from lizard-global-biogeo/raw_data/process-squambase.R, applied
# to every source: min = max -> min = 0 m; max < 100 m -> max = 100 m
correct_limits <- TRUE

bio_vars <- paste0("bio", 1:11)

require_files(ranges_file, inat_file, squam_file, elev_file,
              file.path(bio_dir, sprintf("wc2.1_2.5m_bio_%d.tif", 1:11)))
sources  <- c("none", "squambase", names(inat_sources))

# ---- elevational limits, one row per species x source ---------------------
ranges <- vect(ranges_file)
species <- as.data.frame(ranges)[, c("binomial", "TaxonID")]

squam_all <- read.csv(squam_file, check.names = FALSE) |>
  filter(str_detect(`Species name (Binomial)`, "^Anolis ")) |>
  transmute(squam_name = `Species name (Binomial)`,
            gard_id    = na_if(`GARD id`, ""),
            elev_min   = `Minimum elevation (m)`,
            elev_max   = `Maximum elevation (m)`)

squam <- squam_all |>
  filter(!is.na(gard_id), !is.na(elev_max)) |>
  inner_join(species, by = c("gard_id" = "TaxonID")) |>   # match by GARD id
  transmute(binomial, elev_limit_source = "squambase", elev_min, elev_max)

inat_raw <- read_csv(inat_file, show_col_types = FALSE)
inat <- imap(inat_sources, \(cols, src) {
  inat_raw |>
    transmute(binomial = scientific_name,    # iNat only has names
              elev_limit_source = src,
              elev_min = .data[[cols[1]]],
              elev_max = .data[[cols[2]]])
}) |>
  bind_rows() |>
  semi_join(species, by = "binomial")

limits <- bind_rows(squam, inat)
if (correct_limits) {
  limits <- limits |>
    mutate(elev_min = if_else(elev_min == elev_max, 0, elev_min),
           elev_max = if_else(elev_max < 100, 100, elev_max))
}

# every species x source; elev_max is NA when the species has no limits
grid <- species |>
  expand_grid(elev_limit_source = sources) |>
  left_join(limits, by = c("binomial", "elev_limit_source")) |>
  mutate(has_limits = elev_limit_source == "none" | !is.na(elev_max))

# ---- cell values within each range ------------------------------------------
bio <- rast(file.path(bio_dir, sprintf("wc2.1_2.5m_bio_%d.tif", 1:11)))
names(bio) <- bio_vars
elev <- rast(elev_file)
names(elev) <- "elev"
layers <- crop(c(elev, bio), ext(ranges) + 1)

cells <- terra::extract(layers, ranges) |>
  filter(if_all(c(elev, all_of(bio_vars)), \(x) !is.na(x))) |>
  mutate(binomial = ranges$binomial[ID], .keep = "unused")

# summary of the cells of one source (all cells for "none")
summarise_source <- function(src) {
  src_cells <- if (src == "none") {
    cells
  } else {
    cells |>
      inner_join(filter(limits, elev_limit_source == src), by = "binomial") |>
      filter(elev >= elev_min, elev <= elev_max)
  }
  src_cells |>
    select(binomial, all_of(bio_vars)) |>
    pivot_longer(all_of(bio_vars), names_to = "bio_var") |>
    group_by(binomial, bio_var) |>
    summarise(n_cells = n(), mean = mean(value), min = min(value),
              max = max(value), sd = sd(value), .groups = "drop") |>
    mutate(elev_limit_source = src)
}
summaries <- map(sources, summarise_source) |> bind_rows()
rm(cells)

# ---- assemble long table -------------------------------------------------------
output <- grid |>
  expand_grid(bio_var = bio_vars) |>
  left_join(summaries, by = c("binomial", "elev_limit_source", "bio_var")) |>
  mutate(n_cells = if_else(has_limits, replace_na(n_cells, 0L), NA_integer_),
         elev_limit_source = factor(elev_limit_source, levels = sources),
         bio_var = factor(bio_var, levels = bio_vars)) |>
  arrange(binomial, elev_limit_source, bio_var) |>
  select(binomial, TaxonID, elev_limit_source, elev_min, elev_max, n_cells,
         bio_var, mean, min, max, sd)

dir.create(dirname(output_file), showWarnings = FALSE, recursive = TRUE)
write_csv(output, output_file)
message("Wrote ", nrow(output), " rows (", n_distinct(output$binomial),
        " species x ", length(sources), " sources x ", length(bio_vars),
        " BIO variables) to ", output_file)

# ---- log of what is lost ---------------------------------------------------
squam_no_range <- squam_all |>
  filter(!is.na(elev_max), is.na(gard_id) | !gard_id %in% species$TaxonID) |>
  transmute(binomial = squam_name, elev_limit_source = "squambase",
            reason = if_else(is.na(gard_id), "SquamBase limits but no GARD id",
                             "SquamBase limits but no range in anolis_ranges.gpkg"))

inat_no_range <- inat_raw |>
  filter(!scientific_name %in% species$binomial) |>
  transmute(binomial = scientific_name, elev_limit_source = "inat (all)",
            reason = "iNat name does not match any GARD range name")

no_cells <- output |>
  filter(n_cells == 0) |>
  distinct(binomial, elev_limit_source) |>
  mutate(elev_limit_source = as.character(elev_limit_source),
         reason = if_else(elev_limit_source == "none",
                          "no cell centre with climate data inside the range",
                          "no cell of the range within the elevational limits"))

dir.create(dirname(log_file), showWarnings = FALSE, recursive = TRUE)
write_csv(bind_rows(squam_no_range, inat_no_range, no_cells), log_file)
