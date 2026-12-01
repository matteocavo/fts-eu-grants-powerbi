# Architecture — FTS EU Grants Power BI Dashboard

## Pipeline

```text
European Commission FTS
        ↓
DataCivicLab dataset-incubator (DuckDB SQL: raw → clean → mart, filter paese_beneficiario = Italy)
        ↓
Public clean Parquet files on Google Cloud Storage
        ↓
Power Query M
        ↓
Star schema model
        ↓
DAX measures
        ↓
Power BI report
        ↓
Executive dashboard + live publication/screenshots
```

## Data Access

Power BI reads the public Parquet files directly from Google Cloud Storage:

```text
https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/{year}/fts_eu_grants_{year}_clean.parquet
```

Power Query combines the five annual Parquet files into the `Fact_Grants` table.

The query uses `Web.Contents("https://storage.googleapis.com", [RelativePath = ...])` so the data source remains stable and Power Query avoids privacy/firewall issues caused by dynamically generated full URLs.

## Transformation Layer

Power Query performs:

- annual Parquet loading;
- append/union into a single fact table;
- data type conversion;
- cleanup of city, programme and beneficiary-type keys;
- derivation of `categoria_programma`;
- derivation of `tipo_ente`;
- derivation of `fascia_importo`;
- creation of dimensions through Reference queries.

No external source is required beyond the public Parquet files.

## Semantic Model

```text
Dim_Programma (by programma_code)  ──┐
Dim_TipoBeneficiario                ──┤
Dim_Geografia                       ──┼── 1:* ── Fact_Grants ── *:1 ── Dim_Anno
Dim_Beneficiario                    ──┘
```

Modeling choices:

- single-direction filtering from dimensions to the fact table;
- natural keys derived from the clean dataset columns, except `Dim_Programma`, which joins on the derived `programma_code` (stable programme code) rather than raw `nome_programma`, to avoid punctuation-variant near-duplicates splitting the same programme into multiple dimension rows — see `docs/QA_Data_Validation.md`;
- `Dim_Beneficiario` (one row per `beneficiario_nome`) was added so beneficiary-heavy visuals (e.g. Analisi Beneficiari's Top 10 Beneficiari chart) can use a plain measure + dimensional filter against a proper dimension, instead of a bespoke DAX measure aggregating directly off `Fact_Grants` — faster and easier to maintain;
- no full calendar table, because `anno` represents the FTS annual file and not a transactional date;
- DAX measures centralized in `_Measures`.

## Report Layer

The report is designed as an executive dashboard, not as a generic BI exercise.

Pages:

- Executive Summary
- Funding Landscape
- Beneficiary Intelligence
- Geographic Distribution
- Funding Evolution
- Grant Explorer
- Methodology

Interactions:

- slicers on the analytical pages and cross-filtering between visuals;
- a Grant Explorer page with a detail table and its own slicers (it excludes natural persons);
- no drillthrough, report page tooltips or bookmarks: they were considered at design time but not implemented, and end-user data export is disabled in the report settings.

## Publication Strategy

The `.pbix` file is a local working artifact and must not be versioned.

Public/portfolio assets:

- screenshots;
- live dashboard link;
- README;
- data dictionary;
- architecture notes;
- Power Query and DAX extracts.
