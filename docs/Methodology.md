# Methodology — FTS EU Grants Executive Dashboard

> **Update 2026-11-27.** The figures below describe the 2026-10-29 snapshot (40,444 grants, `Member States and national agencies` label). The model now runs on the files re-published on 2026-11-26: 40,423 grants, 6,083 beneficiaries, operational HHI 0.0359 (class `MEMBER_STATE_LEVEL`, regions included), Top 10 share 42.1%, natural persons aggregated. The 6,083 count is distinct beneficiaries after privacy aggregation; the Grant Explorer page excludes natural persons (40,062 grants, 6,082 beneficiaries). See `docs/QA_Data_Validation.md` and `docs/Data_Snapshot.md`.


## Scope

The dashboard covers direct EU grants to Italian beneficiaries listed in the European Commission Financial Transparency System for 2020-2024.

It does not represent the full EU budget received by Italy. In particular, it is not a substitute for sources on structural funds or shared-management programmes.

## Data Source

The report reads DataCivicLab clean Parquet files published on public Google Cloud Storage:

```text
https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/{year}/fts_eu_grants_{year}_clean.parquet
```

The Power BI model combines five annual files into one fact table.

The clean Parquet files used by this project are already scoped to Italian beneficiaries: `paese_beneficiario = "Italy"` for all records in the 2020-2024 extract. The Power BI model retains `paese_beneficiario` even though it is currently constant, because it makes the dataset scope explicit and keeps the model easier to validate if the upstream source is extended in the future.

The source files re-published on 2026-11-26 contain 40,423 rows/grants, unchanged through the final `Fact_Grants` output. The previous snapshot (2026-10-29) had 40,444 rows and an earlier validation pass 40,449; both are point-in-time figures (see `docs/Data_Snapshot.md` and `docs/QA_Data_Validation.md`).

## Year Interpretation

`anno` is the year of the annual FTS file. It should not be interpreted as:

- project start year;
- project end year;
- payment year;
- actual spending year.

Project dates, when available, are represented by `data_inizio_progetto` and `data_fine_progetto`.

## Beneficiary Location

City, beneficiary country and NUTS2 fields represent the declared location of the beneficiary. They do not necessarily indicate where the project is implemented or where the economic impact takes place.

For this reason, the geographic page should be read as "declared beneficiary location", not as "territorial destination of funds".

The model distinguishes three different geographic concepts:

- `paese_beneficiario`: beneficiary country. In the current clean extract it is always `Italy`, so it defines the Italy-focused scope of the dataset.
- `nuts2`: declared beneficiary location at Italian national/regional level. This is the primary field for the Geographic Distribution page, with caveats for aggregate values such as `Italia` and records not attributable to a NUTS2 region.
- `zona_geografica`: action/benefiting geography when declared. It is populated on a small minority of records and often refers to non-Italian geographies linked to humanitarian aid, cooperation or external action. It should not be used as the primary geography for an Italy-focused map or ranking.

The raw source also includes `paese_beneficiante`, which is not currently loaded in the Power BI model. It describes the benefiting country/area, not the country of the direct beneficiary. Seeing values such as Afghanistan, Lebanon or Ukraine there does not contradict the Italy scope: those records may still have Italian direct beneficiaries.

In the dashboard, blank or `-` values in `nuts2` are labeled as `Non attribuito a NUTS2`. This wording is intentional: QA showed that the largest non-attributed amount is dominated by Member-State-level/RRF records, but the group also contains other cases with city/address information and missing NUTS2 classification. The label therefore avoids implying a specific region or treating all records as simply "national".

Records labelled `Non attribuito a NUTS2` are not homogeneous. 96.32% of the associated funding value (€24.35B out of €25.28B) is linked to beneficiaries classified as `Member States and national agencies`, overwhelmingly Recovery and Resilience Facility (RRF) allocations recorded at Member State level (`REPUBBLICA ITALIANA`, €24.33B). The remaining 3.68% (€929M) relates to ordinary beneficiaries — decentralised EU agencies, universities, research bodies, companies — with a declared city but no assigned NUTS2 classification.

A split by `tipo_beneficiario` was tested to separate these two populations: it correctly isolates 100% of the RRF/Repubblica Italiana block, but leaves a residual of €16.47M (48 rows — regional/provincial bodies such as Provincia Autonoma di Trento, Regione Umbria, Regione Sicilia) tagged as `Member States` despite not being part of the national administrative block. This residual is immaterial (0.015% of the total dataset), so the split was not implemented in Power Query to avoid adding ETL complexity for negligible analytical benefit.

`Italia` is also a special value in `nuts2`, but it has a different meaning from `Non attribuito a NUTS2`. It is a declared national-level/aggregate classification value from the source data, not a region and not a fallback label. In the 2020-2024 extract it contains 16,761 rows (41.44% of dataset rows) and €56.84B (52.32% of dataset amount).

The `Italia` bucket is heavily affected by the same administrative-registration pattern documented for `Non attribuito a NUTS2`: 85.05% of its funding value (€48.34B) is linked to beneficiaries classified as `Member States and national agencies`, and 84.55% (€48.06B, 6 rows) comes from Recovery and Resilience Facility (RRF) records for `REPUBBLICA ITALIANA`. However, the residual after excluding Member States/RRF is material: 16,441 rows and €8.49B, equal to 14.94% of the `Italia` bucket and 7.8% of the entire dataset amount.

That residual is roughly balanced across Public Bodies (34%), International Organisations (34%) and Private Companies (32%). Top beneficiaries include World Food Programme, INDIRE, FAO, Galleria di Base del Brennero, INAPP, CNR, Leonardo, Agenzia Italiana Cooperazione allo Sviluppo, Terna and Rete Ferroviaria Italiana. City completeness also shows the mixed nature of the bucket: 98.29% of `Italia` rows have a declared `beneficiario_citta`, but by amount 85% of the bucket has no declared city because the value is dominated by the RRF/Repubblica Italiana records.

For this reason, `Italia` must not be plotted alongside actual NUTS2 regions without a clear caveat. It mixes a small number of very large administrative/RRF records with a large and material population of ordinary nationally registered beneficiaries.

**Page-level design choice: `Italia` is excluded on Geographic Distribution, kept on Grant Explorer.** The two pages answer different questions, so they treat this value differently by design, not by oversight:

- **Geographic Distribution** compares NUTS2 regions against each other (a ranking/map use case). `Italia` is not a region and is not comparable to `Lombardia` or `Veneto` on that axis, so it is excluded from the NUTS2 slicer and chart there.
- **Grant Explorer** is the raw-record exploration page: its purpose is to let a user see and filter every individual grant, including national/administrative-level records such as RRF allocations to `REPUBBLICA ITALIANA`. Excluding `Italia` from its `nuts2` slicer would hide a legitimate, analytically important slice of the data (anyone wanting to isolate all RRF/national-level grants needs to be able to filter to `Italia`). It is therefore intentionally left selectable there.

In short: `Italia` is excluded where the page assumes territorial comparability between regions, and included where the page's job is to expose the underlying data as-is.

## Masked Beneficiaries

The FTS model supports masked beneficiaries such as `*****` for privacy reasons. In that case, multiple real entities may collapse into the same visible value.

The dashboard includes `% Beneficiari Mascherati` as a continuous QA control. In the current Italian 2020-2024 extract the measure returns 0%, but the control remains in the model for future refreshes.

## Funding Concentration HHI and Member-State-Level Registration

During QA, `Funding Concentration HHI` returned approximately 0.73: an initially surprising value for 6,148 distinct beneficiaries (raw, case-sensitive count at the time of this investigation — see the beneficiary-modelling fix below; the final dashboard count after case-insensitive dedup is 6,120). The investigation traced the result to one dominant beneficiary label: **REPUBBLICA ITALIANA* REPUBLIQUE ITALIENNE ITALIAN REPUBLIC**, with 507 rows and €92.57 billion, around 85% of total contracted funding. That share alone explains most of the observed HHI (0.85² ≈ 0.7225).

The concentration is almost entirely explained by Recovery and Resilience Facility records:

- 6 RRF rows account for €91.58 billion;
- the beneficiary type is `Member States and national agencies`;
- the dominant responsible department is `ECFIN - Directorate-General for Economic and Financial Affairs`;
- the pattern starts from 2021, consistently with the RRF/PNRR timeline.

This is not a data quality error. The Financial Transparency System records some instruments, especially the **Recovery and Resilience Facility (RRF)**, at Member State level rather than final-beneficiary level. RRF is formally disbursed to the Member State, which then redistributes it nationally through the PNRR; FTS does not expose that internal redistribution.

The raw beneficiary-level HHI therefore measures the concentration of the *administrative registration structure*, not the concentration of *operational funding recipients*. These are two different analytical questions and require two different KPIs.

Adopted convention:

- `Funding Concentration HHI`: raw measure, faithful to how FTS records the data, including Member States. Useful for QA/methodology and for making the registration artifact visible.
- `Funding Concentration HHI Excl Member States`: executive/operational measure, excluding Member-State-level beneficiaries through `tipo_beneficiario`. It is used to read concentration among operational beneficiaries such as companies, universities, NGOs and local/regional public entities.

This is a central methodological point of the project: the KPI and the data were correct; the initial interpretation was incomplete until the source registration mechanism was understood.

**UX consequence.** Because every KPI on the Beneficiary Intelligence page is operational (Excl Member States by design), the `tipo_beneficiario` slicer on that page excludes `Member States and national agencies` as a selectable value. Leaving it selectable would let a user filter the page to the one category the KPIs are defined to ignore, returning `BLANK()` across the page — a dead-end UX path rather than a data or DAX bug. The raw, unfiltered `Member States` figures remain available via the `Funding Concentration HHI` (raw) measure and the Executive Summary / Geographic Distribution pages.

**Implementation note.** The first version of `Funding Concentration HHI Excl Member States` tested each beneficiary's type with `CALCULATE(SELECTEDVALUE(Fact_Grants[tipo_beneficiario]))`, which returns `BLANK` whenever a beneficiary's rows don't all share one identical `tipo_beneficiario` value — and `BLANK <> "text"` evaluates to `TRUE`, so the exclusion silently never fired and the measure matched the raw HHI exactly, even after the fix was deployed. This was caught during executive-summary QA (the card kept showing 0.7269 instead of a materially lower value). The fix replaces the `SELECTEDVALUE` test with `CALCULATE(COUNTROWS(...)) = 0`, which is never ambiguous, and wraps the comparison in `TRIM()` to absorb stray whitespace in the source text. See `dax/Advanced_KPIs.dax` for the corrected measure.

**Implementation note (Variazione YoY % / Grant Growth %).** The first version of `Variazione YoY %` computed `[Importo Contrattato Totale] - [Importo Anno Precedente]` over `[Importo Anno Precedente]`, relying on `[Importo Contrattato Totale]` to already be filtered to a single year by an external slicer or visual context. On the Funding Evolution page's KPI card — which has no year slicer, since `anno` is the dimension being charted, not a filter — `[Importo Contrattato Totale]` resolved to the grand total across all five years, producing (€108.6B − €27.86B) / €27.86B ≈ 290%. The same wrong figure was already live on the Executive Summary card before this was caught, since that page also has no single-year filter on its KPI row.

The fix makes the measure context-independent: both `CurrentYear`/`CurrentAmount` and `PreviousAmount` are computed explicitly inside the measure via `VAR`, rather than assuming the caller's filter context isolates one year. Verified: 2024 (€23.26B) vs 2023 (€27.86B) now correctly returns ≈ -16.5% on both the Funding Evolution and Executive Summary pages. See `dax/Core_Measures.dax` for the corrected measure.

## NUTS2 Temporal Consistency

During QA of the Geographic Distribution page, `Veneto` and `Non attribuito a NUTS2` showed year-dependent rankings inconsistent with a normal multi-year regional distribution: `Veneto`'s all-years total (€20.05B) is almost entirely a single 2024 record, and the region has zero rows before 2024, while `Lombardia` (a comparable-sized region) has ordinary multi-year presence.

The investigation traced this to one legal commitment, `SI2.1048168`, the Recovery and Resilience Facility (RRF) allocation to **REPUBBLICA ITALIANA* REPUBLIQUE ITALIENNE ITALIAN REPUBLIC** — the same beneficiary documented above under "Funding Concentration HHI and Member-State-Level Registration". The raw annual Parquet files on GCS were inspected directly, read-only, with no files modified. For this legal commitment, every identifying attribute is stable across years — `beneficiario_nome`, `nome_programma` (European Recovery and Resilience Facility), `tipo_beneficiario` (`Member States and national agencies`), `paese_beneficiario` (`Italy`), `codice_gruppo_beneficiario` (`LE01`) — except `nuts2`, which changes year by year:

| Anno | rif_bilancio | nuts2 | Importo |
|---|---|---|---|
| 2021 | SI2.852494.1 | Non attribuito a NUTS2 | €23.73B |
| 2022 | SI2.852494.2 | Italia | €24.20B |
| 2023 | SI2.852494.3 / .4 | Italia | €23.85B |
| 2024 | SI2.852494.5 / .6 | Veneto | €19.90B |

Because every other attribute of the same underlying commitment is unchanged and only `nuts2` varies, this is a characteristic of the FTS source data, not an artifact introduced by the DataCivicLab Parquet extraction or by the Power BI model (Fact_Grants applies no transformation to `nuts2`). For large Member-State-level administrative allocations — chiefly RRF — the source's NUTS2 classification is not temporally stable, and appears to reflect year-specific administrative registration criteria rather than a fixed territorial attribute of the beneficiary.

No correction is applied in the model. `nuts2` is shown as published by the source for every year. Consequently, the Geographic Distribution page should be read as a snapshot of declared beneficiary location for the selected year(s), not as a stable time series for Member-State-level/RRF beneficiaries — year-over-year comparisons involving `Veneto`, `Italia` or `Non attribuito a NUTS2` should carry this caveat.

## NUTS2 Label Normalization (Valle d'Aosta)

QA of the `nuts2` slicer on Geographic Distribution and Grant Explorer found two visually near-identical values for the same NUTS2 region:

- `Valle d'Aosta/Vallee d'Aoste` (missing the French accent on "Vallée")
- `Valle d'Aosta/Vallée d'Aoste` (correct accented form)

Both strings identify the same NUTS2 region — the source parquet carries an inconsistent spelling of the accent across annual files, not two different regions. Left uncorrected, Power BI treats them as two distinct slicer values, silently splitting the region's funding total across two rows.

This is a source-level spelling/accent inconsistency, not a semantic recoding: no meaning changes, only the accented character is corrected to the standard French spelling. The fix is applied in Power Query (`powerquery/Fact_Grants.m`), in a `NUTS2Normalizzato` step immediately after the existing `ChiaviPulite` cleanup step, so the semantic model always contains a single canonical value: `Valle d'Aosta/Vallée d'Aoste`. No DAX measures were changed.

## Derived Classifications

`categoria_programma`, `tipo_ente` and `fascia_importo` are derived in Power Query.

They are useful for dashboard navigation, but they are not official European Commission taxonomies.

Implications:

- new or renamed programmes may fall into "Altri programmi";
- entity type depends on textual patterns and flags;
- classification rules should be reviewed at every annual refresh.

## Funding Metrics

Primary metric:

```text
importo_contrattato
```

Secondary metrics:

```text
importo_contrattato_stimato
importo_consumato_stimato
```

Amounts are expressed in euros.

## Concentration Metrics

The dashboard includes portfolio-style analytics indicators:

- Top 10 beneficiaries share;
- Top 20 beneficiaries share;
- Herfindahl-style funding concentration index, reported both including and excluding Member State beneficiaries;
- Program Diversity Index.

These indicators describe the shape of the distribution; they do not make a normative judgment. Top N share and beneficiary ranking are subject to the same caveat as HHI: a Member State beneficiary may hold the first position because of how RRF is registered.
