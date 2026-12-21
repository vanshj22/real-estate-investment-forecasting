<div align="center">

# 🏙️ Real Estate Investment Forecasting

**Statistical apartment price modeling, Gauss-Markov validation, and suburb-level investment strategy across 458 Victorian suburbs in R (`tidyverse`).**

[![Origin](https://img.shields.io/badge/Origin-UNSW%20Coursework%20(DATA9001)-0F2942?style=for-the-badge)](#project-scope)
[![Executive PDF](https://img.shields.io/badge/2--Page%20Case%20Study-Executive%20PDF-D95D39?style=for-the-badge)](docs/report.pdf)
[![R + tidyverse](https://img.shields.io/badge/Stack-R%20%7C%20tidyverse%20%7C%20broom-0E7C7B?style=for-the-badge)](#r--tidyverse-workflow)
[![Dataset](https://img.shields.io/badge/Dataset-Public%20(458%20Suburbs)-3776AB?style=for-the-badge)](data/README.md)

### 📄 [Read the 2-Page Executive PDF](docs/report.pdf) &nbsp;&middot;&nbsp; 🧹 [Open tidyverse EDA Notebook](notebooks/01_eda_and_cleaning.Rmd) &nbsp;&middot;&nbsp; 📈 [Modeling & CV Script](scripts/02_modeling_and_forecasting.R) &nbsp;&middot;&nbsp; 🔍 [Methodology & Audit Notes](docs/methodology_and_audit.md)

<br/>

[![2-Page Executive Summary Preview](figures/writeup_preview.png)](docs/report.pdf)
*Click above to open the full 2-page Executive Case Study PDF (`docs/report.pdf`).*

</div>

---

> [!NOTE]
> **Coursework Scope & Public Data:** Built for **UNSW Sydney DATA9001 (Assignment 2, T2 2025)**. All three public coursework CSVs (`458` suburbs each) are included under [`data/`](data/) for one-command reproducibility. Original submitted models (`Model 1` vs. `Model 2`) are reproduced to the exact dollar; post-submission polish (`tidyverse`/`broom` refactor, Gauss-Markov tests, 10-fold CV, 95% prediction intervals, and bug fixes) is transparently logged in [`docs/methodology_and_audit.md`](docs/methodology_and_audit.md).

---

## Highlights at a Glance

| Metric | Verified Result | Why It Matters |
| :--- | :--- | :--- |
| **Dataset & ETL Audit** | **458 Victorian suburbs** (`100%` 1:1 join) | Vectorized `tidyverse` cleaning fixed `1` price typo (`"309334x"`), `1` NA, `1` 10× outlier (`$4.2M`), and `22` negative unemployment rates |
| **Best Model (`Model 2`)** | **Adj. R² = 0.6475** (`RMSE = $69.3K`) | Concave `poly(Pop_Growth, 2)` (`p = 3.9e-4`) captures diminishing returns and beats Linear baseline (`$70.3K`) |
| **10-Fold Cross-Validation** | **CV RMSE = `$70.1K ± $7.3K`** | Confirms Model 2 generalizes better out-of-sample than Linear (`$70.7K ± $7.7K`); non-significant interactions flagged honestly |
| **Gauss-Markov Validation** | **All Assumptions Passed** | Breusch–Pagan `p = 0.302` (homoskedastic), Shapiro–Wilk `p = 0.892` (normal), VIF `≤ 1.26`, max Cook's D `0.056` |
| **Balanced Commercial Pick** | **Albert Park** (`Mid-Range, Priority`) | `$317.8K → $461.5K` (`95% PI: $321K–$602K`); **#3 state-wide in pure fundamental demographic lift (`+$27.5K`)** |

---

## Overview & `tidyverse` Workflow

A Victorian property developer needed suburb-level guidance on where to deploy apartment capital next year. Rather than relying on raw descriptive rankings, this pipeline audits and joins three multi-source tables in idiomatic **R (`tidyverse` + `broom`)**, benchmarks Linear vs. Quadratic+Interaction OLS regressions with formal assumption tests and 10-fold CV, and decomposes predicted upside into **Valuation Gap (mean reversion)** vs. **Fundamental Demographic Lift**.

```mermaid
flowchart LR
    A["3 Public Suburb CSVs<br/>458 suburbs (100% overlap)"] --> B["tidyverse Audit & ETL<br/>readr | stringr | dplyr::across"]
    B --> C["EDA & Visuals<br/>ggplot2 | forcats | ggrepel"]
    C --> D["OLS + 10-Fold CV<br/>broom | lmtest | car::vif"]
    D --> E["Tiered Forecasts<br/>95% PI | Gap vs. Lift"]
```

### R & `tidyverse` Stack

| Package | Key Verbs Used | Pipeline Role |
| :--- | :--- | :--- |
| **`readr` & `stringr`** | `read_csv()`, `write_csv()`, `parse_number()`, `str_detect()`, `str_extract()` | Type-safe I/O, programmatic pre-clean anomaly flagging (`"309334x"`), and tier label extraction |
| **`dplyr` & `tidyr`** | `left_join()`, `if_else()`, `across()`, `case_when()`, `slice_max(..., by = ...)`, `pivot_longer()` | 3-table join, vectorized `abs()` unemployment fix, 3-tier segmentation, and long-format reshaping |
| **`purrr` & `broom`** | `imap_dfr()`, `map_dfr()`, `glance()`, `tidy(conf.int = TRUE)`, `augment()` | Functional model benchmarking, 10-fold CV aggregation, 95% CIs, and Cook's distance diagnostics |
| **`ggplot2` & `forcats`** | `fct_reorder()`, `geom_label_repel()`, `label_dollar()`, `stat_qq()` | Publication-grade 300-DPI editorial charts with zero label overlap |

---

## Model Benchmark & Diagnostics

| Model Specification | Terms | R² | Adj. R² | AIC / BIC | In-Sample RMSE | 10-Fold CV RMSE |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Model 2 (Quadratic + Interactions)** | 7 | **0.6521** | **0.6475** | **11,526 / 11,559** | **$69,339** | **$70,071 ± $7,258** |
| **Model 1 (Linear Baseline)** | 5 | 0.6421 | 0.6389 | 11,535 / 11,560 | $70,333 | $70,706 ± $7,698 |

![Fitted vs Actual 2023 Prices](figures/fig07_fitted_vs_actual.png)

<p align="center">
  <img src="figures/fig01_correlation_matrix.png" width="49%" alt="Correlation Matrix"/>
  <img src="figures/fig03_top20_pop_growth.png" width="49%" alt="Top 20 Population Growth"/>
</p>

- **Population growth is the dominant driver (`r = 0.64`, `p = 5.4e-44`):** Concave quadratic curvature (`p = 3.9e-4`) confirms diminishing price gains at extreme growth; `Historical_median_income` is negligible (`r = -0.02`) and was excluded from `Model 2`.
- **Policy & labor effects:** Priority Growth Areas add **`+$177.8K`** (`p = 1.3e-5`), while every `+1%` in unemployment reduces median price by **`-$12.7K`** (`p = 0.009`).
- **Honest model audit:** Both interaction terms are statistically non-significant (`p = 0.897` and `p = 0.317`), explaining why `BIC` barely moves (`11,559` vs. `11,560`).

---

## Commercial Tradeoff & Next-Year Recommendations

> [!IMPORTANT]
> **Mean Reversion vs. Fundamental Growth:** Under direct `Projected_demographic.csv` features, **Montrose** ranks #1 on raw `%` return (`+301.8%`: `$67.2K → $269.8K`, 95% PI `$132K–$408K`; `+428.5%` / `$354.9K` under the original Bull-Case `+15% pop` sensitivity). However, decomposing the forecast reveals **95.5% (`+$193.7K`)** is a *Valuation Gap* (mean reversion from an anomalously low `$67K` baseline), whereas pure *Fundamental Demographic Lift* is only **`+$9.0K`**. Removing an original `abs()` bug also revealed that **183 of 458 suburbs (40.0%)** carry negative implied price changes.

<p align="center">
  <img src="figures/fig05_top10_forecast.png" width="49%" alt="Top 10 Forecast"/>
  <img src="figures/fig06_price_vs_return_segments.png" width="49%" alt="Price Segments"/>
</p>

| Price Tier | Top Suburb | 2023 Actual | Base Forecast [95% PI] | Valuation Gap | Fundamental Lift | Zone |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **Affordable** | **MONTROSE** | `$67,157` | `$269,827` [`$132K–$408K`] | `+$193,652` | `+$9,018` (`+3.5%`) | Regular |
| **Mid-Range** | **ALBERT PARK** | `$317,800` | `$461,470` [`$321K–$602K`] | `+$116,198` | **`+$27,472` (`+6.3%`)** | Priority |
| **Premium** | **KINGSBURY** | `$379,990` | `$506,471` [`$367K–$646K`] | `+$103,976` | `+$22,504` (`+4.7%`) | Regular |

- **Balanced commercial picks:** **Albert Park** (Mid-Range Priority Zone, `#3` state-wide in fundamental lift) and **Mildura** (Affordable, `#2` fundamental lift at `+$27.7K`) combine undervaluation with genuine projected demographic momentum.

---

## Technical Details & Diagnostics

<details>
<summary><b>📊 Expand Regression Diagnostics, Residual Analysis & Priority-Zone EDA</b></summary>

<br/>

![Model 2 4-Panel Diagnostics](figures/fig04_model2_diagnostics.png)

<p align="center">
  <img src="figures/fig02_unemp_vs_pop_priority.png" width="49%" alt="Unemployment vs Pop by Priority"/>
  <img src="figures/fig08_top20_residuals.png" width="49%" alt="Top 20 Suburb Residuals"/>
</p>

</details>

<details>
<summary><b>🧮 Expand Model 2 Coefficient Table (<code>broom::tidy</code>) & Data-Quality Audit</b></summary>

<br/>

| Term | Estimate | Std. Error | t-stat | p-value | Sig. |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `(Intercept)` | `$369,369` | `$6,911` | `53.45` | `2.93e-197` | `***` |
| `poly(Pop_Growth, 2)1` | `+$2,333,004` | `$149,975` | `15.56` | `5.43e-44` | `***` |
| `poly(Pop_Growth, 2)2` | `-$327,162` | `$91,483` | `-3.58` | `3.86e-04` | `***` |
| `Historical_unemployment_rate` | `-$12,650` | `$4,799` | `-2.64` | `0.0087` | `**` |
| `Historical_priority_growth_area` | `+$177,795` | `$40,372` | `4.40` | `1.33e-05` | `***` |
| `Unemp : Pop_Growth` | `-$127` | `$974` | `-0.13` | `0.8966` | `ns` |
| `Priority : Pop_Growth` | `-$9,359` | `$9,335` | `-1.00` | `0.3166` | `ns` |

| Raw Data Issue (`results/data_quality_audit.csv`) | Rows | Example | Exact `tidyverse` Fix |
| :--- | :---: | :--- | :--- |
| Non-numeric price string | 1 | `NORLANE: "309334x"` | `stringr::str_detect()` → `readr::parse_number()` (`$309,334`) |
| Missing historical median income | 1 | `POINT LONSDALE: NA` | `dplyr::if_else()` → column mean (`$134,322.08`) |
| Extreme 10× price outlier (IQR) | 1 | `MAFFRA: $4,202,660` | `dplyr::if_else()` → column median (`$308,809.50`) |
| Negative unemployment rates (Hist / Proj) | 22 / 22 | `TATURA: -3.05%`, `FRANKSTON: -2.01%` | `mutate(across(ends_with("unemployment_rate"), abs))` |

</details>

<details>
<summary><b>📁 Expand Repository Structure & tidyverse Code Excerpt</b></summary>

```text
real-estate-investment-forecasting/
├── README.md                              # 60-second visual case study
├── install_packages.R                     # One-command R dependency setup
├── data/                                  # 3 raw public CSVs + cleaned CSV + SCHEMA.md
├── notebooks/
│   ├── 01_eda_and_cleaning.Rmd            # tidyverse audit, ETL & EDA figures
│   └── 03_model_experiments.Rmd           # Exploratory log-linear & polynomial benchmark
├── scripts/
│   └── 02_modeling_and_forecasting.R      # OLS, broom, Gauss-Markov, 10-fold CV & forecasts
├── figures/                               # 8 editorial 300-DPI PNGs + writeup_preview.png
├── results/                               # 10 machine-readable CSV outputs
└── docs/
    ├── report.pdf                         # 2-page Executive Case Study PDF
    └── methodology_and_audit.md           # Coursework vs. post-submission audit log
```

```r
# Vectorized tidyverse ETL excerpt (notebooks/01_eda_and_cleaning.Rmd)
final_data <- apartments_raw |>
  left_join(historical_raw, by = "Suburb_name") |>
  left_join(projected_raw, by = "Suburb_name") |>
  mutate(
    Median_price_2023 = parse_number(Median_price_2023),
    Historical_median_income = if_else(is.na(Historical_median_income), mean(Historical_median_income, na.rm = TRUE), Historical_median_income),
    Median_price_2023 = if_else(Suburb_name == "MAFFRA", median(Median_price_2023, na.rm = TRUE), Median_price_2023),
    across(ends_with("unemployment_rate"), abs)
  )
```

</details>

---

## Quickstart

```bash
git clone https://github.com/vanshj22/real-estate-investment-forecasting.git
cd real-estate-investment-forecasting
Rscript install_packages.R
Rscript -e "rmarkdown::render('notebooks/01_eda_and_cleaning.Rmd'); source('scripts/02_modeling_and_forecasting.R')"
```
