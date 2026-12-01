# FTS EU Grants — Power BI Analysis of EU Direct Funding to Italian Beneficiaries

**English | [Italiano](README.it.md)**

![Executive Summary of the FTS EU Grants dashboard](assets/screenshots/executive-summary.png)

An interactive Power BI analysis of European Union direct-management grants awarded to Italian beneficiaries (2020–2024). It turns record-level data from the Commission's Financial Transparency System (FTS) into a seven-page executive dashboard, backed by a documented data model, DAX measures, Power Query transformations, independent SQL validation and an explicit privacy treatment of personal data.

**Live dashboard:** [open the report](https://app.powerbi.com/view?r=eyJrIjoiNjNjMDVkOWQtNTllNS00MmUzLWI4OGEtN2IwNTdjYjNiYWNkIiwidCI6IjgwNjZmMmRlLTgxZDctNGVjNC04Y2E5LTgzNzVjOTA4NjViNSJ9) (Power BI, Publish to web; page titles are in Italian) · [PDF export](reports/DataCivicLab_FTS_EU_Grants.pdf)

> **Scope.** The project covers EU *direct-management* funding registered in FTS for beneficiaries in Italy. It does not represent all EU money received by Italy and excludes structural funds under shared management.

## Key figures

Verified and published on 27 November 2026, on the files re-published by DataCivicLab on 26 November 2026.

| KPI | Value |
|---|---|
| Contracted amount | **€108.6 billion** |
| Grants | **40,423** |
| Distinct beneficiaries (publishable model) | **6,083** |
| Operational HHI (excluding Member State level) | **0.0359** |
| Top 10 beneficiaries share (operational) | **42.1%** |
| Recovery and Resilience Facility (RRF) share of the amount | **84.3%** |
| Year-on-year change | **−16.5%** |
| Programmes | 140 |
| Report pages | 7 |

**Reading the beneficiary count.** 6,083 is the number of distinct beneficiaries *after privacy aggregation*: the 361 rows of natural persons are merged into one entry, so the figure is not comparable one-to-one with the raw source count (6,109). The Grant Explorer page excludes natural persons and shows 40,062 grants and 6,082 beneficiaries. The beneficiary card on the Beneficiary Intelligence page displays "6K" because of number formatting.

**Current figures vs. the 29 October snapshot.** An earlier version of the dashboard, built on the files available on 29 October 2026, showed 40,444 grants, 6,120 beneficiaries and an operational HHI of 0.0361. Those values are **historical**: they are kept only in [`docs/Data_Snapshot.md`](docs/Data_Snapshot.md) and in the clearly labelled historical sections of [`docs/QA_Data_Validation.md`](docs/QA_Data_Validation.md) and [`docs/Methodology.md`](docs/Methodology.md). The differences come from the upstream files (−21 rows, natural persons) and from a label change in `tipo_beneficiario` that required re-mapping the Member State class; they are explained and reconciled in the snapshot page.

## What this project demonstrates

- **Business-question driven analysis**: how much direct EU funding reaches Italian beneficiaries, which programmes concentrate it, who receives it, how concentrated it is, where beneficiaries are declared, and how the profile changed over five years.
- **Domain-aware KPI design**: a raw Herfindahl–Hirschman Index of about 0.73 turned out to be mathematically correct but misleading (see the validation case below), so the model keeps a raw HHI and an *operational* HHI.
- **Data quality and validation**: independent recomputation of the KPIs in SQL (DuckDB), a source check script, and a documented QA log.
- **Fail-closed controls**: a new or retired `tipo_beneficiario` label stops the Power Query refresh, the operational DAX measures and the preflight script, instead of silently distorting a KPI.
- **Privacy by design**: natural persons are aggregated and stripped of identifying attributes before they reach the report.
- **Dimensional modelling and DAX**: star schema, single-direction relationships, documented measures (`dax/`) in a dedicated `_Measures` table.
- **Dashboard design and storytelling**: executive layout, consistent visual language, explicit caveats on the page where they matter.
- **Reproducible documentation**: methodology, data dictionary, architecture notes, limitations and a verification log.

## Questions the dashboard answers

- How much EU direct funding reaches Italian beneficiaries?
- Which programmes concentrate most of the resources?
- Who receives the funds, and how concentrated is the distribution?
- Where are the declared beneficiaries located?
- How did the funding profile change between 2020 and 2024?

## Validation case: an HHI that was correct but not useful

During KPI validation the HHI came out unusually high (about `0.73`). Instead of changing the formula, the DAX logic, the ETL and the source data were checked. 507 records for **REPUBBLICA ITALIANA\* REPUBLIQUE ITALIENNE ITALIAN REPUBLIC** are worth €92.57 billion, and six Recovery and Resilience Facility grants alone account for €91.58 billion. FTS registers them at Member State level (label `Member States` in the 26 November 2026 files, `Member States and national agencies` in earlier ones), mainly under `ECFIN - Directorate-General for Economic and Financial Affairs`.

Conclusion: the raw HHI is correct and faithful to how FTS records RRF funds, but it does not answer the executive question "how concentrated is funding among operational beneficiaries?". The model therefore keeps two measures: `Funding Concentration HHI` (raw, faithful to the source) and `Funding Concentration HHI Excl Member States` (operational KPI used on the Executive Summary; regions and provinces are included).

## Preview

The seven report pages, exported from the published report. Full PDF: [`reports/DataCivicLab_FTS_EU_Grants.pdf`](reports/DataCivicLab_FTS_EU_Grants.pdf).

| Page (Power BI tab → visible title) | What it shows |
|---|---|
| Executive Summary → *Sintesi Esecutiva* | headline KPIs, yearly trend, funding mix, top beneficiaries and programmes |
| Funding Landscape → *Panorama dei Finanziamenti* | distribution by programme and category, with the RRF effect |
| Beneficiary Intelligence → *Analisi Beneficiari* | operational concentration (HHI, top 10 share) and main beneficiaries |
| Geographic Distribution → *Distribuzione Geografica* | declared beneficiary location by NUTS2 region, with caveats |
| Funding Evolution → *Evoluzione dei Finanziamenti* | 2020–2024 trend, RRF vs. other programmes |
| Grant Explorer → *Esplora Grant* | detail table with filters (natural persons excluded) |
| Methodology → *Metodologia* | scope, source, NUTS2 and RRF caveats |

![Executive Summary](assets/screenshots/executive-summary.png)
![Funding Landscape](assets/screenshots/funding-landscape.png)
![Beneficiary Intelligence](assets/screenshots/beneficiary-intelligence.png)
![Geographic Distribution](assets/screenshots/geographic-distribution.png)
![Funding Evolution](assets/screenshots/funding-evolution.png)
![Grant Explorer](assets/screenshots/grant-explorer.png)
![Methodology](assets/screenshots/methodology.png)

## Architecture and data model

![Architecture](assets/architecture/architecture.svg)

```text
FTS (European Commission, annual XLSX)
        ↓  DataCivicLab pipeline (DuckDB SQL: raw → clean → mart, filter paese_beneficiario = Italy)
Public parquet files on Google Cloud Storage
        ↓
Power Query M  →  Fact_Grants + dimensions
        ↓
DAX measures (_Measures)
        ↓
Power BI executive dashboard
```

```text
Dim_Programma          ──┐
Dim_TipoBeneficiario   ──┤
Dim_Geografia          ──┼── 1:* ── Fact_Grants ── *:1 ── Dim_Anno
Dim_Beneficiario       ──┘
```

`Tipo_Map` is a small helper table (label → class, status) used by the fail-closed control. Details: [`docs/Architecture.md`](docs/Architecture.md), [`docs/Data_Dictionary.md`](docs/Data_Dictionary.md).

## Privacy and personal data

The files published on 26 November 2026 include beneficiaries of type `Private Persons` (361 rows in 2020–2024). Under Article 38(7) of the EU Financial Regulation, personal data must be removed two years after the end of the financial year of commitment, and the source is already withdrawing them. In the model:

- natural persons are merged into a single entry (`Persone fisiche (aggregato)`) and lose city, NUTS2, VAT number, grant object, place of action and dates; amounts, year, programme and type are kept, so counts and economic aggregates do not change;
- the Grant Explorer page excludes them (page filter on the class `NATURAL_PERSON`), the type slicers do not offer them, and end-user data export is disabled;
- no individual record of a natural person appears in any visual.

Residual risk: differences between aggregates with and without natural persons can still reveal the order of magnitude of their total (about €13.8 million out of €108.6 billion).

## Reproducing the analysis

The `.pbix` file is **not** versioned; the model can be rebuilt from the code in this repository.

1. In Power BI Desktop, add `storage.googleapis.com` as a public data source, then create the queries in this order: `powerquery/Tipo_Map.m`, `powerquery/Fact_Grants.m`, `powerquery/Dimensions.m` (see [`powerquery/README.md`](powerquery/README.md) for the relationships).
2. Deploy the measures with `scripts/Import_DAX_Measures.csx` from Tabular Editor 2, or paste `dax/Core_Measures.dax` and then `dax/Advanced_KPIs.dax` manually (see [`dax/README.md`](dax/README.md)).
3. Optional independent checks (Python 3 with `duckdb`):

```text
py -m pip install duckdb
py scripts\check_tipo_labels.py     # fail-closed check on tipo_beneficiario labels (run before every refresh)
py scripts\run_validation.py        # recomputes the KPIs in SQL from the public parquet files
```

On 27 November 2026 the validation ran 31 checks against the re-published files with 0 differences. Script comments and some scripts' messages are in Italian.

Public parquet pattern (years 2020–2024):

```text
https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/{year}/fts_eu_grants_{year}_clean.parquet
```

Grain: 1 row = 1 grant/beneficiary record in the annual FTS file.

## Repository structure

```text
.
├── README.md / README.it.md        bilingual entry points (English / Italian)
├── LICENSE                         MIT (original code and documentation)
├── assets/
│   ├── screenshots/                7 PNG, one per report page
│   └── architecture/               architecture diagram
├── docs/                           technical documentation (English)
│   ├── Architecture.md
│   ├── Data_Dictionary.md
│   ├── Data_Snapshot.md            historical snapshot of 29 Oct 2026 and reconciliation
│   ├── Methodology.md
│   └── QA_Data_Validation.md
├── dax/                            Core_Measures.dax, Advanced_KPIs.dax
├── powerquery/                     Fact_Grants.m, Dimensions.m, Tipo_Map.m
├── powerbi/                        powerbi_theme.json (report theme: View → Themes → Browse for themes)
├── scripts/                        Import_DAX_Measures.csx, check_source_data.py,
│                                   check_tipo_labels.py, run_validation.py,
│                                   validate_kpis.sql, tipo_beneficiario_map.csv
└── reports/                        PDF export of the report
```

The `.pbix`, parquet data, backups and local working notes are excluded from version control ([.gitignore](.gitignore)).

## Technical stack

Power BI Desktop · Power Query M · DAX · star schema modelling · Tabular Editor 2 (measure deployment) · SQL (DuckDB) and Python 3 for validation · public parquet files on Google Cloud Storage.

## DataCivicLab

This repository is a **personal project** by Matteo Cavo. It is **not** an official DataCivicLab repository, and DataCivicLab does not endorse it. The author is a member of the DataCivicLab core team.

[DataCivicLab](https://dataciviclab.org/) is an Italian civic-tech community that makes public data more readable and reusable.

- GitHub organization: [github.com/dataciviclab](https://github.com/dataciviclab)
- Website: [dataciviclab.org](https://dataciviclab.org/)
- FTS EU Grants pipeline: [`dataset-incubator/candidates/fts-eu-grants`](https://github.com/dataciviclab/dataset-incubator/tree/main/candidates/fts-eu-grants)

| | Who | What |
|---|---|---|
| **This repository** | Matteo Cavo | Power BI dashboard, analytical model, DAX measures, Power Query transformations, validation (SQL checks, fail-closed controls), privacy treatment and documentation |
| **Upstream** | DataCivicLab | Ingestion and preparation pipeline and the clean parquet files, built from the European Commission's FTS data |

No DataCivicLab logo or brand asset is distributed in this repository; the credit is textual. See "Trademarks" below.

## Data sources

- **Primary source**: [Financial Transparency System (FTS)](https://ec.europa.eu/budget/financial-transparency-system/), European Commission, annual files 2020–2024. Data are not included in this repository.
- **Preparation pipeline and clean parquet files**: DataCivicLab, [`dataset-incubator/candidates/fts-eu-grants`](https://github.com/dataciviclab/dataset-incubator/tree/main/candidates/fts-eu-grants) (organization: [github.com/dataciviclab](https://github.com/dataciviclab), website: [dataciviclab.org](https://dataciviclab.org/)).

## Limitations

- FTS covers EU funding under direct and indirect management; shared-management funds (up to 75% of EU budget spending, according to the FTS site) such as the structural funds are out of scope and are covered by other sources such as OpenCoesione.
- `anno` is the year of the FTS file, not the start, end or payment date of a project.
- `nuts2` is the declared location of the beneficiary, not the territorial destination of the funds. "Italia" is a national aggregate, not a region, and is excluded from the regional comparison.
- A large share of the amount has no NUTS2 attribution (€25.29 billion, 96.2% of it at Member State level, mostly RRF).
- Programme category, beneficiary entity type and amount band are derived classifications for navigation, not official Commission taxonomies.
- The 6,083 beneficiary count depends on the privacy aggregation (see above).
- Operational HHI and Top 10 share exclude Member State level beneficiaries by design; the raw HHI is documented in the methodology.

## Licenses and attributions

| Component | Owner | License / terms |
|---|---|---|
| Original code and documentation (DAX, Power Query, scripts, `docs/`, README files, `powerbi_theme.json`, architecture diagram) | Matteo Cavo | MIT, see [LICENSE](LICENSE) |
| FTS data | European Commission | Not included. FTS does not state its own license; the Commission's [legal notice](https://commission.europa.eu/legal-notice_en) applies (EU content under CC BY 4.0 unless stated otherwise, with attribution and indication of changes; logos and names excluded; rights of third parties and identifiable natural persons to be checked; last read 27 Nov 2026) |
| Pipeline and clean parquet (`dataset-incubator`, GCS) | DataCivicLab | `dataset-incubator` is MIT-licensed (Copyright 2026 DataCivicLab). Not duplicated here; the parquet files carry no license of their own, the source's terms apply |
| DataCivicLab name and logo | DataCivicLab | Not included as files. No authorization or brand guidelines found; textual credit only |
| Published Power BI report (link and PDF) | Matteo Cavo | Published with "Publish to web"; screenshots and PDF are illustrative, data remain under the source's terms |

The MIT license covers the original code and documentation only. It is **not** extended to the datasets, trademarks or third-party content listed above.

### Trademarks

The DataCivicLab mark is not distributed as a file, but it remains visible inside the report output: in the footer and header of the seven screenshots, in the PDF footer, and in the published report and `.pbix` (not versioned). These are shown as project output, not as reusable brand resources; if DataCivicLab indicates a different use, they will be replaced with unbranded versions.

## Author

**Matteo Cavo** — Data & BI Analyst · [GitHub](https://github.com/matteocavo) · [LinkedIn](https://www.linkedin.com/in/matteo-cavo/) · [Portfolio](https://matteocavo.github.io/)
