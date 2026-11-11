# Data processing: Anolis ranges, elevational limits and temperature

This document describes how the derived datasets in `derived_data/` are built
and what is lost at each step. Counts are from the run of 2026-11-11; the
`derived_data/logs/` files list every dropped record and are rewritten on each
run, so check them if the inputs change.

## Quick start for collaborators

What is in git and what is not:

- **In git:** the scripts, the cleaned iNaturalist observations
  (`raw_data/`), and every output in `derived_data/` (including
  `anolis_ranges.gpkg` and the logs). To analyse the results you only need to
  clone the repository.
- **Not in git** (too large, or published elsewhere): the GARD range maps,
  SquamBase, and the WorldClim rasters. They live in `external_data/`
  (gitignored), or in the folder named by the `ANOLIS_EXT_DATA` environment
  variable. All paths are set in `scripts/paths.R`.

To rerun the pipeline, from the project root:

```sh
Rscript scripts/get_external_data.R            # once: WorldClim + elev_masked.tif,
                                               # and checks for GARD / SquamBase
Rscript scripts/make_inat_elevation_ranges.R   # step 1, needs only raw_data/
Rscript scripts/make_anolis_ranges.R           # step 2, needs GARD (optional:
                                               # output already in git)
Rscript scripts/make_anolis_climate_summaries.R  # steps 3-4
```

R packages: `tidyverse`, `terra`, `rnaturalearth`, `geodata`.

### Getting the external inputs

| Input | Put it at | How |
|---|---|---|
| GARD 1.7 ranges (~860 MB) | `external_data/gard/Gard_1_7_ranges.*` | Manual download from [Zenodo 6499637](https://zenodo.org/records/6499637) or Dryad [doi:10.5061/dryad.9cnp5hqmb](https://doi.org/10.5061/dryad.9cnp5hqmb). Only needed for step 2 |
| SquamBase 1.0 | `external_data/squamBase.csv` | Manual download from Dryad [doi:10.5061/dryad.76hdr7t3b](https://doi.org/10.5061/dryad.76hdr7t3b) (distributed as .xlsx); save the species-trait sheet as CSV |
| WorldClim 2.1 2.5' BIO1–BIO19 and elevation | `external_data/climate/wc2.1_2.5m/` | Downloaded by `get_external_data.R` (`geodata::worldclim_global`) |
| Elevation masked to land | `external_data/elev_masked.tif` | Built by `get_external_data.R`: WorldClim elevation masked to Natural Earth 1:10m land with lakes erased |
| Natural Earth 1:10m land and lakes | `derived_data/natural_earth/` | Downloaded automatically on first use |

If you already have these files elsewhere, symlink them into
`external_data/` instead of copying them.

## Inputs

| Input | Location | Notes |
|---|---|---|
| iNaturalist observations | `raw_data/anolis_inat_obs_cleaned.csv` | 130,018 observations; already restricted to positional accuracy < 300 m |
| GARD 1.7 range maps | `external_data/gard/Gard_1_7_ranges.shp` | Roll et al. 2017; Caetano et al. 2022. Read only, never modified |
| SquamBase | `external_data/squamBase.csv` | Meiri 2024; minimum and maximum elevation, GARD id |
| Elevation | `external_data/elev_masked.tif` | WorldClim 2.1 elevation, 2.5', masked to land (Natural Earth land minus lakes) |
| Temperature BIO variables | `external_data/climate/wc2.1_2.5m/wc2.1_2.5m_bio_{1..11}.tif` | WorldClim 2.1, 2.5', same grid as the elevation |
| Land and lakes | Natural Earth 1:10m, downloaded to `derived_data/natural_earth/` | Same polygons used for `elev_masked.tif` |

## Step 1. iNaturalist elevational limits

Script: `scripts/make_inat_elevation_ranges.R` →
`derived_data/inat_elevation_ranges.csv`

1. Drop observations identified only to genus (`scientific_name == "Anolis"`):
   **7 observations**.
2. Drop observations with no elevation: **483 observations**. This removes
   all observations of *A. agassizi* (2), so it has no iNat limits.
3. (Optional, off) drop observations with positional accuracy worse than a
   threshold.
4. For each species, compute the number of observations, the min and max
   elevation, and the 0.5/99.5, 2.5/97.5 and 5/95 percentiles.

Result: **138 species**. Sample sizes range from 1 to 92,221 observations
(median 43); 32 species have fewer than 10 observations, so their percentile
limits are close to their min and max.

Log: `derived_data/logs/inat_elevation_ranges_dropped.csv`

## Step 2. Anolis range maps without water

Script: `scripts/make_anolis_ranges.R` → `derived_data/anolis_ranges.gpkg`

1. Read GARD 1.7 polygons whose `binomial` starts with "Anolis ":
   **429 species**.
2. Repair invalid geometries (`terra::makeValid`): 5 polygons.
3. Clip each range to Natural Earth 1:10m land with lakes erased. This is the
   same mask used for `elev_masked.tif` (see `scripts/get_external_data.R`),
   applied to the polygons instead of the raster.
4. Drop species with no land left: **3 species** (*A. altavelensis*,
   *A. desechensis*, *A. kahouannensis*), all on islets missing from the
   1:10m land polygons.

Result: **426 species**. Most ranges keep nearly all their area (median
99.9%), but some small-island species lose most of it to the coarse
coastline (e.g. *A. fairchildi* keeps 8%, *A. nubilus* 16%).

Ranges are **not** refined by elevation in this step.

Log: `derived_data/logs/anolis_ranges_dropped.csv`

## Step 3. Elevational limits per species and source

Done in `scripts/make_anolis_climate_summaries.R`.

| Source (`elev_limit_source`) | Lower limit | Upper limit |
|---|---|---|
| `none` | none | none |
| `squambase` | SquamBase minimum | SquamBase maximum |
| `inat_min_max` | lowest iNat observation | highest iNat observation |
| `inat_99` | 0.5th percentile | 99.5th percentile |
| `inat_95` | 2.5th percentile | 97.5th percentile |
| `inat_90` | 5th percentile | 95th percentile |

**Matching to ranges**

- SquamBase is matched to GARD by GARD id. SquamBase lists 440 *Anolis*:
  - 94 have no maximum elevation;
  - 12 have a GARD id that is not in GARD 1.7, apparently species described
    or split after GARD 1.7 (*A. australis*, *doris*, *higuey*, *hispaniolae*,
    *neglectus*, *nemonteae*, *quimbaya*, *ravifaux*, *richteri*, *riparius*,
    *robinsoni*, *tequendama*).
  - This leaves **334 species** with SquamBase limits and a range. This is
    more than the 300 *Anolis* in `lizard-global-biogeo/data/squambase.rds`,
    because `process-squambase.R` also drops species without a Tonini et al.
    name.
- iNat has no GARD id, so it is matched by species name. 10 of 138 iNat names
  match no GARD range (*A. aridius*, *australis*, *callainus*, *higuey*,
  *hispaniolae*, *maynardii*, *nemonteae*, *ravifaux*, *richteri*,
  *saxatilis*). Most are the same post-GARD species; some may be synonyms that
  could be matched by hand. This leaves **128 species** with iNat limits and a
  range.

**Corrections** (from `lizard-global-biogeo/raw_data/process-squambase.R`,
applied to every source; switch off with `correct_limits <- FALSE`):

- If the minimum equals the maximum, set the minimum to 0 m, because a single
  recorded elevation is not a lower limit.
- If the maximum is below 100 m, raise it to 100 m, because the mean
  elevation of a ~4.6 km cell rarely matches the elevation of a coastal
  locality.

## Step 4. Temperature within each range

Done in `scripts/make_anolis_climate_summaries.R` →
`derived_data/anolis_bio_temperature_summaries.csv`.

1. Extract elevation and BIO1–BIO11 for every 2.5' cell whose centre falls
   inside each range. Drop cells with any missing value.
   - *A. agassizi* (Malpelo Island, 7.6 km²) has no such cell, so it has
     values for no source.
2. For each species and source, keep the cells whose elevation lies within
   the limits (inclusive). For `none`, keep all cells.
3. For each BIO variable, compute the mean, min, max and SD across the kept
   cells.

### Output format

The output is long, with one row per species × source × BIO variable
(426 × 6 × 11 = 28,116 rows):

| Column | Meaning |
|---|---|
| `binomial`, `TaxonID` | GARD species name and id |
| `elev_limit_source` | see Step 3 |
| `elev_min`, `elev_max` | limits used, in m, after corrections (NA for `none`) |
| `n_cells` | number of cells summarised; **0** = the species has limits but no cell of its range falls within them; **NA** = the species has no limits from this source |
| `bio_var` | `bio1` … `bio11` |
| `mean`, `min`, `max`, `sd` | across cells; NA when `n_cells` is 0 or NA; `sd` is NA when `n_cells` is 1 (33 species for `none`) |

BIO units: °C, except `bio3` (isothermality, %) and `bio4` (SD × 100).

### Species with values, per source

| Source | With values | No limits (NA) | Limits but 0 cells |
|---|---|---|---|
| `none` | 425 | 0 | 1 |
| `squambase` | 308 | 92 | 26 |
| `inat_*` (each) | 126 | 298 | 2 |

**Why the 0-cell cases happen.** Most of these species have tiny ranges
(1–6 cells) and a narrow elevational band, so no cell's mean elevation falls
inside the band. For example, *A. lamari*'s cells are at 3340–3663 m but its
SquamBase band is 1600–1630 m. A few look more like a mismatch between the
range map and the limits:

- *A. mestrei*: 169 cells at 7–418 m vs SquamBase 700–800 m.
- *A. terraealtae*: highest cell 102 m vs SquamBase 290–310 m.

The iNat 0-cell species are *A. concolor* and *A. divius*.

Log: `derived_data/logs/climate_summaries_dropped.csv`

## Overall

| Step | Species |
|---|---|
| GARD *Anolis* ranges | 429 |
| After removing water | 426 |
| With ≥ 1 cell of climate data (`none`) | 425 |
| With SquamBase limits and ≥ 1 cell within them | 308 |
| With iNat limits and ≥ 1 cell within them | 126 |
