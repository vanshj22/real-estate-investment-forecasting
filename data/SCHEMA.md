# Data Schema & Raw Anomaly Audit

All three raw tables share an exact **1:1 overlap of 458 unique Victorian suburbs** (`0` duplicate rows, `458 / 458` join match on `Suburb_name`).

## 1. `Apartment_prices.csv`

| Column | Raw Type | Cleaned Type | Description & Observed Anomalies |
| :--- | :--- | :--- | :--- |
| `Suburb_name` | `character` | `character` | Uppercase Victorian suburb name (458 unique values) |
| `Median_price_2023` | `character` | `numeric` (AUD) | Baseline 2023 median apartment price. Raw file contains `1` non-numeric typo (`NORLANE = "309334x"`, parsed via `readr::parse_number()` to `$309,334`) and `1` extreme 10× IQR outlier (`MAFFRA = $4,202,660`, replaced with column median `$308,809.50`). |

## 2. `Historical_demographic.csv`

| Column | Raw Type | Cleaned Type | Description & Observed Anomalies |
| :--- | :--- | :--- | :--- |
| `Suburb_name` | `character` | `character` | Join key (458 unique suburbs) |
| `Historical_population_growth` | `numeric` (%) | `numeric` (%) | Past-year population growth rate (%) |
| `Historical_median_income` | `numeric` (AUD) | `numeric` (AUD) | Past-year median income. Contains `1` missing value (`POINT LONSDALE = NA`, imputed with column mean `$134,322.08` to match original `EDA.Rmd`). |
| `Historical_unemployment_rate` | `numeric` (%) | `numeric` (%) | Past-year unemployment rate (%). Contains `22` impossible negative values (e.g., `TATURA = -3.05%`, `FRANKSTON = -2.01%`), corrected via `dplyr::mutate(across(ends_with("unemployment_rate"), abs))`. |
| `Historical_priority_growth_area` | `integer` (`0`/`1`) | `integer` (`0`/`1`) | Binary indicator for government-designated priority growth area (`1` = Priority, `0` = Regular) |

## 3. `Projected_demographic.csv`

| Column | Raw Type | Cleaned Type | Description & Observed Anomalies |
| :--- | :--- | :--- | :--- |
| `Suburb_name` | `character` | `character` | Join key (458 unique suburbs) |
| `Projected_population_growth` | `numeric` (%) | `numeric` (%) | Next-year projected population growth rate (%) |
| `Projected_median_income` | `numeric` (AUD) | `numeric` (AUD) | Next-year projected median income (AUD) |
| `Projected_unemployment_rate` | `numeric` (%) | `numeric` (%) | Next-year projected unemployment rate (%). Contains `22` negative values mirroring the historical table (`TATURA = -3.13%`, `FRANKSTON = -2.05%`), corrected via `abs()`. |
| `Projected_priority_growth_area` | `numeric` (`0.0`/`1.0`) | `numeric` (`0`/`1`) | Next-year priority growth area flag |

## 4. `merged_cleaned_data.csv`

Generated directly by [`notebooks/01_eda_and_cleaning.Rmd`](../notebooks/01_eda_and_cleaning.Rmd) with `458` rows, `10` columns, `0` missing values, and all unemployment rates `>= 0`. Full machine-readable audit output is stored in [`results/data_quality_audit.csv`](../results/data_quality_audit.csv).
