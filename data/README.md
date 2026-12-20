# Dataset Overview (`data/`)

This repository includes the full multi-source Victorian suburb datasets used in **UNSW DATA9001 (Fundamentals of Data Science — Assignment 2)** so the entire `tidyverse` cleaning, modeling, and forecasting pipeline can be reproduced out of the box.

## Included Files

| File | Rows | Columns | Role |
| :--- | :---: | :---: | :--- |
| `Apartment_prices.csv` | 458 | 2 | Raw 2023 median apartment prices by Victorian suburb (contains 1 non-numeric typo and 1 extreme 10× outlier) |
| `Historical_demographic.csv` | 458 | 5 | Raw historical population growth, median income, unemployment rate, and priority growth area flag (contains 1 `NA` and 22 negative unemployment rates) |
| `Projected_demographic.csv` | 458 | 5 | Next-year projected demographic features used as test inputs for forecasting (contains 22 negative unemployment rates) |
| `merged_cleaned_data.csv` | 458 | 10 | Merged and cleaned analysis table generated programmatically by `notebooks/01_eda_and_cleaning.Rmd` |

> **Data Context Note:** These CSVs are public coursework datasets supplied for DATA9001 to simulate Victorian suburb-level apartment pricing and demographic relationships (including injected data-quality issues for ETL assessment). They are **not** live CoreLogic/ABS feeds and should be interpreted as an academic modeling dataset rather than live financial advice.

See [`SCHEMA.md`](SCHEMA.md) for exact column types, ranges, and raw anomaly documentation.
