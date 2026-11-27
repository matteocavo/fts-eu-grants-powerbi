# QA Data Validation — FTS EU Grants

This document records the main data validation checks performed before dashboard design decisions were finalized.

## Summary

The dataset is correctly scoped to Italian beneficiaries. The main conceptual issue found during QA was not a wrong extract, but a semantic distinction between beneficiary geography and action/benefiting geography.

Recommended modeling choices:

- keep `paese_beneficiario` in the model to make the Italy scope explicit;
- use `nuts2` as the primary geography for the Italy-focused Geographic Distribution page;
- treat `zona_geografica` as a caveat/detail field, not as the main Italy geography;
- keep both raw and operational concentration KPIs for the RRF/Member State registration issue.

> **Historical sections.** From "Source Scope Validation" to "Final QA Decision" the figures (40,449 / 40,444 rows, 6,148 / 6,120 beneficiaries, `Member States and national agencies` label) describe the 2026-10-29 snapshot or earlier passes and are kept as a record. Current figures (40,423 grants, 6,083 beneficiaries, HHI 0.0359) are in the last three sections.

## Source Scope Validation

**Point-in-time result.** The table below (40,449 rows) reflects an earlier, independent validation pass against the raw parquet via `scripts/check_source_data.py`, run before the row-count resolution documented immediately after the table. Read the figures below as a historical snapshot, not the current authoritative count — see "Row-count resolution" below.

The public DataCivicLab clean Parquet files for 2020-2024 contained, at that earlier validation pass:

| Check | Result |
|---|---:|
| Total rows | 40,449 |
| Distinct beneficiaries | 6,148 |
| Total contracted amount | €108,638,357,896 |
| `paese_beneficiario = Italy` | 40,449 rows |
| Share of rows with `paese_beneficiario = Italy` | 100% |
| Share of amount with `paese_beneficiario = Italy` | 100% |

Conclusion: the clean extract is not a global FTS dataset. It is already scoped to Italian direct beneficiaries.

**Row-count resolution.** Earlier source validation recorded 40,449 rows. The current live source loaded by Power Query contains 40,444 rows already at the initial `Table.Combine` (`Unione`) step, before any transformation, and this count was independently confirmed by grouping a temporary reference query by `anno` at that same first step (8,484 / 6,129 / 10,329 / 8,559 / 6,943 = 40,444). No rows are dropped anywhere in the Power Query pipeline — every subsequent step (`TipiCorretti` through `AddProgrammaCode`) carries the same 40,444 total through to the final `Fact_Grants` output, matching the live `Numero Grant` card exactly. At the time (2026-10-29 snapshot) the dashboard therefore used **40,444 grants** (superseded: 40,423 since the 2026-11-26 files); this is not a Power Query filtering, deduplication, or model bug. The difference from the earlier 40,449 figure likely reflects a point-in-time difference in the source files, but this was not independently revalidated outside Power BI in this pass.

**Beneficiary-count note.** 6,148 (above) is the raw distinct-beneficiary count from the original case-sensitive investigation, before the case-insensitive dedup fix described in "Dimension Modelling Fix" and "Dim_Beneficiario" below. The dashboard unique-beneficiary count in the 2026-10-29 snapshot was 6,120 (now 6,083 after privacy aggregation; `Dim_Beneficiario`, `Numero Beneficiari Univoci`).

## Raw Geographic Fields

Relevant geographic fields available in the Parquet schema:

- `beneficiario_citta`
- `paese_beneficiario`
- `nuts2`
- `zona_geografica`
- `luogo_azione`
- `paese_beneficiante`

`paese_beneficiario` identifies the country of the direct beneficiary. In this extract it is always `Italy`.

`paese_beneficiante` identifies the benefiting country/area and can contain values such as Afghanistan, Lebanon, Ukraine or Ethiopia. This does not mean that the beneficiary is foreign.

## Geography Completeness

| Field | Populated rows | Total rows | Populated share |
|---|---:|---:|---:|
| `zona_geografica` | 2,807 | 40,449 | 6.94% |
| `nuts2` | 38,532 | 40,449 | 95.26% |
| `beneficiario_citta` | 39,555 | 40,449 | 97.79% |
| `luogo_azione` | 2,808 | 40,449 | 6.94% |

`zona_geografica` is mostly blank and should not drive the Italy-focused geography page. It is more appropriate as a methodological caveat or detail field for international/external-action records.

## NUTS2 Distribution

Top `nuts2` values by contracted amount:

| NUTS2 | Rows | Contracted amount | Share of total amount |
|---|---:|---:|---:|
| Italia | 16,761 | €56.84B | 52.32% |
| blank / `Non attribuito a NUTS2` | 1,917 | €25.28B | 23.27% |
| Veneto | 489 | €20.05B | 18.45% |
| Lombardia | 9,610 | €2.14B | 1.97% |
| Lazio | 1,633 | €1.61B | 1.48% |
| Piemonte | 2,779 | €698.75M | 0.64% |
| Toscana | 479 | €393.12M | 0.36% |
| Liguria | 1,363 | €363.00M | 0.33% |

Interpretation: `nuts2` is the best available field for declared beneficiary geography, but it mixes true regional labels with aggregate values such as `Italia` and records not attributable to a NUTS2 region. The dashboard labels blank/`-` values as `Non attribuito a NUTS2`. The page should be titled and documented as declared beneficiary location, not final territorial destination of funds.

## NUTS2 Italia Records

`Italia` is a declared national-level/aggregate classification value in the source data. It is not a region and not a fallback label.

| Check | Result |
|---|---:|
| Rows with `nuts2 = Italia` | 16,761 |
| Contracted amount | €56.84B |
| Share of dataset rows | 41.44% |
| Share of dataset amount | 52.32% |

The bucket is strongly affected by Member-State-level/RRF registration:

| Segment | Rows | Contracted amount | Share of `Italia` amount |
|---|---:|---:|---:|
| `Member States and national agencies` | 317 | €48.34B | 85.05% |
| RRF records | 6 | €48.06B | 84.55% |
| Residual excluding Member States/RRF | 16,441 | €8.49B | 14.94% |

Unlike the €16.47M / 0.015% residual found in the blank-NUTS2 split evaluation, the `Italia` residual is material: it represents 7.8% of the entire dataset amount.

The residual is split roughly evenly by amount:

| Beneficiary type | Residual amount share |
|---|---:|
| Public Bodies | 34% |
| International Organisations | 34% |
| Private Companies | 32% |

Top residual beneficiaries include World Food Programme, INDIRE, FAO, Galleria di Base del Brennero, INAPP, CNR, Leonardo, Agenzia Italiana Cooperazione allo Sviluppo, Terna and Rete Ferroviaria Italiana.

City completeness confirms the mixed nature of the bucket:

| Check | Result |
|---|---:|
| Rows with declared `beneficiario_citta` | 98.29% |
| Amount with no declared city | 85.00% |

Conclusion: `Italia` must not be plotted alongside actual NUTS2 regions without a clear caveat. It mixes a small number of very large administrative/RRF records with a large, material population of ordinary nationally registered beneficiaries.

## NUTS2 Non-Attributed Records

The non-attributed NUTS2 group is material and should not appear as `(blank)` in the dashboard.

| Check | Result |
|---|---:|
| Rows with blank/`-` NUTS2 | 1,917 |
| Contracted amount | €25.28B |
| Share of rows | 4.74% |
| Share of amount | 23.27% |
| Distinct beneficiaries | 386 |
| Distinct programmes | 84 |

The group is dominated by Member-State-level/RRF records:

| Beneficiary | Rows | Contracted amount |
|---|---:|---:|
| `REPUBBLICA ITALIANA* REPUBLIQUE ITALIENNE ITALIAN REPUBLIC` | 212 | €24.33B |
| `EUROPEAN FOOD SAFETY AUTHORITY*...` | 13 | €538.45M |
| `UNIVERSITA DEGLI STUDI DI TRENTO*...` | 163 | €50.21M |
| `FONDAZIONE BRUNO KESSLER*` | 144 | €41.58M |

The largest single non-attributed record is an RRF/ECFIN entry for the Italian Republic:

| Programme | Department | Rows | Contracted amount |
|---|---|---:|---:|
| European Recovery and Resilience Facility | ECFIN | 1 | €23.73B |

Conclusion: the correct dashboard label is not `National`, because the group also contains non-RRF records with city/address information but missing NUTS2 classification. The safest user-facing label is `Non attribuito a NUTS2`.

✅ Blank NUTS2 split evaluation — tested a `tipo_beneficiario = "Member States and national agencies"` split to separate the RRF/Repubblica Italiana administrative block from ordinary unclassified beneficiaries. The split isolates the RRF block cleanly but leaves a €16.47M / 48-row residual (regional/provincial bodies) classified as `Member States`. Residual judged immaterial (0.015% of total dataset), so the split was not implemented in Power Query.

## NUTS2 Spelling Duplication (Valle d'Aosta)

Reviewing the `nuts2` slicer on Geographic Distribution and Grant Explorer surfaced two near-identical entries splitting one region's total across two rows:

| Original value | Issue |
|---|---|
| `Valle d'Aosta/Vallee d'Aoste` | Missing the French accent on "Vallée" |
| `Valle d'Aosta/Vallée d'Aoste` | Correct accented spelling |

Both strings identify the same NUTS2 region — a source-side spelling inconsistency across annual files, not two territorial entities. Because Power BI compares slicer/group-by values as exact text, the unaccented variant was rendering as a second, separate region with its own row count and contracted-amount total.

❌ → ✅ Fix: proposed canonical value is the correctly accented `Valle d'Aosta/Vallée d'Aoste`. Implemented as a `NUTS2Normalizzato` step in `powerquery/Fact_Grants.m`, applied immediately after the existing `ChiaviPulite` cleanup step, so the semantic model always carries a single canonical label for the region. This is a spelling/accent correction only — no other `nuts2` values were touched, and no DAX measures were modified.

This finding prompted a broader audit of the full distinct `nuts2` value list for other accent/apostrophe/case/whitespace duplicates (e.g. `Emilia-Romagna`, `Friuli-Venezia Giulia`, `Trentino-Alto Adige`, the autonomous provinces). Full distinct-value list for the 2020-2024 extract, sorted by contracted amount:

| nuts2 | Rows | Contracted amount |
|---|---:|---:|
| Italia | 16,761 | €56.84B |
| Non attribuito a NUTS2 | 1,917 | €25.28B |
| Veneto | 489 | €20.05B |
| Lombardia | 9,610 | €2.14B |
| Lazio | 1,633 | €1.61B |
| Piemonte | 2,779 | €698.75M |
| Toscana | 479 | €393.12M |
| Liguria | 1,363 | €363.00M |
| *(remaining regions/provinces — Campania, Emilia-Romagna, Sicilia, Puglia, Abruzzo, Sardegna, Provincia Autonoma di Bolzano/Bozen, Basilicata, Friuli-Venezia Giulia, Provincia Autonoma di Trento, Marche, Calabria, Umbria, Molise, Valle d'Aosta/Vallée d'Aoste)* | — | — |

Each of these labels was checked against its expected canonical Italian NUTS2 spelling (accents, apostrophes, hyphenation, capitalization). `Valle d'Aosta` was the only region with two competing spellings in the source; no other region name in the current 2020-2024 extract showed a second, accent/case/whitespace-only variant.

## RRF / HHI Validation

The high raw HHI was traced to a real administrative registration pattern:

| Check | Result |
|---|---:|
| Beneficiary | `REPUBBLICA ITALIANA* REPUBLIQUE ITALIENNE ITALIAN REPUBLIC` |
| Rows | 507 |
| Contracted amount | €92.57B |
| Beneficiary type | `Member States and national agencies` |
| Main programme driver | Recovery and Resilience Facility |
| Six RRF rows | €91.58B |

Conclusion: the raw HHI is mathematically correct, but its interpretation requires domain context. It reflects Member-State-level registration of RRF flows, not only operational concentration among final or local beneficiaries.

The model therefore keeps:

- `Funding Concentration HHI`: raw source-faithful measure;
- `Funding Concentration HHI Excl Member States`: executive/operational measure excluding Member-State-level beneficiaries.

## Dimension Modelling Fix — Duplicate-Key Refresh Errors (2026-08)

Refresh started failing with `Column 'tipo_beneficiario' in table 'Dim_TipoBeneficiario' contains a duplicate value 'Private Persons'`, and the same pattern was later confirmed in `Dim_Programma`.

**Root cause.** `Dim_Programma`, `Dim_TipoBeneficiario` and `Dim_Geografia` were originally built with `Table.Distinct(Colonne, {"key"})` in Power Query. `Table.Distinct` compares text **case-sensitively**, but Power BI's VertiPaq relationship-key uniqueness check is **case-insensitive**. The source data contains genuine case-variant duplicates — e.g. `Private Persons` / `Private persons`, `...Decentralised Agencies` / `...Decentralised agencies` — so `Table.Distinct` left both rows in the dimension while Power BI still saw one duplicate key, and refresh failed. In other words: the dimensions were built at a wider grain (raw casing) than the actual relationship key (case-insensitive).

**Fix.** Rebuilt all three dimensions in `powerquery/Dimensions.m` using `Table.Group` on a normalized key (`Text.Lower(Text.Trim([column]))`) instead of `Table.Distinct`:

- one row per normalized key, guaranteed unique against the case-insensitive relationship check;
- the canonical raw-cased value for each group is chosen deterministically via `List.Mode` (most frequent casing in the source), falling back to `List.First`;
- descriptive/helper columns (`categoria_programma`, `dipartimento_responsabile`, `tipo_ente`, flags, `nuts2`, etc.) are aggregated deterministically via `List.First(List.RemoveNulls(...))`;
- `Dim_TipoBeneficiario[tipo_beneficiario_it]` is now re-derived case-insensitively, fixing a latent bug where mis-cased rows (e.g. `Private persons`) fell through the old case-sensitive `if` chain and were never translated to Italian.

Row counts after the fix: `Dim_Programma` 151 → 149 rows, `Dim_TipoBeneficiario` unique on `tipo_beneficiario` (11 rows, `Private Persons` confirmed unique), `Dim_Geografia` unique on `beneficiario_citta`. `Fact_Grants[nome_programma]` and `Fact_Grants[tipo_beneficiario]` were **not** modified — Power BI's relationship match is case-insensitive, so a single canonical-cased dimension row still matches every case-variant fact row without needing a normalized key column on the fact side. No DAX measures were changed.

`Dim_Geografia[nuts2]` is kept for completeness but is a caveat field, not a clean dimension attribute: `beneficiario_citta` is not strictly functionally dependent on `nuts2` in the source (a handful of cities map to more than one NUTS2 code), so `Dim_Geografia[nuts2]` should not be used for NUTS2 reporting. NUTS2 visuals (Geographic Distribution's Top 15 chart and Regione (NUTS2) slicer, Grant Explorer's Regione (NUTS2) slicer and table column) were audited and repointed to use `Fact_Grants[nuts2]` directly.

## Dim_Beneficiario — Beneficiary-Grain Dimension (2026-08)

The "Top 10 Beneficiari per Finanziamento" visual on Analisi Beneficiari was slow and, before this fix, depended on a bespoke DAX measure (`Top 10 Beneficiaries Funding Excl Member States`) to exclude Member States from the ranking.

**Fix.** Added `Dim_Beneficiario` to `powerquery/Dimensions.m`: one row per `beneficiario_nome` (6,120 rows), built the same way as the other dimensions — `Table.Group` on a normalized key, canonical raw value via `List.Mode`, helper attributes (`beneficiario_display`, `tipo_beneficiario`, `tipo_beneficiario_it`, `tipo_ente`, `flag_ong`, `flag_no_profit`) aggregated via `List.First(List.RemoveNulls(...))`. Power BI auto-created the `Dim_Beneficiario[beneficiario_nome]` (1) → `Fact_Grants[beneficiario_nome]` (*) relationship (single filter direction) on Close & Apply.

The visual now uses `Dim_Beneficiario[beneficiario_display]` on the axis, the plain `Importo Contrattato Totale` measure on values, a visual-level Top N filter (top 10 by that measure), and a dimensional filter `Dim_Beneficiario[tipo_beneficiario] does not contain "Member States"` — chosen over an exact-match "is not" filter because the source contains two distinct categories, `Member States` and `Member States and national agencies`, and only a substring filter excludes both. This is a simple measure + dimensional filter, not a custom DAX measure, which is both faster and easier to maintain. Verified: Repubblica Italiana no longer appears, the chart loads instantly, and the resulting list (World Food Programme, INDIRE, FAO, EFSA, Galleria di Base del Brennero, INAPP, CNR, Agenzia Italiana Cooperazione allo Sviluppo, Leonardo) matches the expected operational reading from the earlier RRF/HHI validation above.

## Dim_Programma — Near-Duplicate Program Names (2026-08)

The Top Programmi visuals on Sintesi Esecutiva and Panorama dei Finanziamenti showed duplicate bars for the same program — two "European Recovery..." bars and two "Neighbourhood..." bars each carrying part of the true total.

**Root cause.** The case-normalization fix above (see "Dimension Modelling Fix — Duplicate-Key Refresh Errors") groups `Dim_Programma` on a normalized `nome_programma` key and resolved refresh errors, but it does not collapse near-duplicate program names that share the same leading program code and differ only in trailing punctuation — e.g. `CODE (incl. Technical Assistance)` vs `CODE (incl - Technical Assistance)`. These are two different `nome_programma` values (and two different normalized-case keys), so each produced its own `Dim_Programma` row and its own bar, even though both belong to the same program.

**Fix.** Introduced `programma_code` as the true dimensional key instead of raw `nome_programma`:

- `powerquery/Fact_Grants.m` — added `programma_code = Text.BeforeDelimiter([nome_programma], " ")` as the final step: the token before the first space in `nome_programma` (the source's own program code prefix).
- `powerquery/Dimensions.m` — `Dim_Programma` rewritten to group on `Fact_Grants[programma_code]` instead of on `nome_programma`. Columns: `programma_code`, `nome_programma_canonical` (most frequent raw `nome_programma` per code, via `List.Mode` with a `List.First` fallback, same pattern as the other dimensions), `categoria_programma`, `dipartimento_responsabile`, and `Program Display Clean` — `nome_programma_canonical` with the `programma_code` prefix stripped (via `Text.PositionOf`/`Text.Range` on the first space), used as the axis/legend label so visuals show the human-readable program name rather than the raw code-prefixed string.
- Report visuals repointed to `Dim_Programma[Program Display Clean]`: Sintesi Esecutiva's Top Programmi and Panorama dei Finanziamenti's Top 10 Programmi per Finanziamento (Y-axis field and Top N filter both rebuilt against the new field), plus Grant Explorer's Programma column.
- DAX measures referencing the removed `Dim_Programma[nome_programma]` / `Dim_Programma[Program Display]` columns (`Program Diversity Index`, `Programma Principale per Beneficiario`, `Average Grant per Program`) were updated to the equivalent correct column per use case — `programma_code` for grouping/ranking iteration, `Program Display Clean` for label/display output — with no change to business logic.

**Impact.** `Dim_Programma` row count: 149 → 140 (program-code grain collapses the punctuation-variant near-duplicates that survived the case-normalization fix). No duplicate bars remain in either Top Programmi visual; totals (€108.6bn contracted, 40,444 grants, 6,120 beneficiaries) are unchanged, confirming this was a dimension-grain fix with no effect on fact-table rows or amounts.

## Final QA Decision

The dashboard can keep the narrative "direct EU grants to Italian beneficiaries".

Required caveats:

- the dataset does not represent all EU funds received by Italy;
- the geographic page shows declared beneficiary location, not final destination of funds;
- `zona_geografica` and `paese_beneficiante` refer to action/benefiting geography and must not be confused with beneficiary country;
- RRF/PNRR-related records can dominate concentration metrics because FTS registers some flows at Member State level.

## Independent re-computation against the republished source (2026-11-27)

`scripts/run_validation.py` was run on the five public parquet files (2020-2024) as served on 2026-11-27. The DataCivicLab pipeline re-published all of them on 2026-11-26 11:52 UTC (new FTS export, `toolkit` 1.53.0; the bucket keeps no earlier version). The published Power BI report was built from the previous files, so the two no longer coincide. The snapshot itself is documented in `docs/Data_Snapshot.md`. Nothing in the model, the measures or the published report was changed.

| Check | Report / docs | Re-published files | Reading |
|---|---|---|---|
| Total contracted amount | €108.6bn | €108.6bn | match |
| Rows | 40,444 | 40,423 (-21: 2020 -4, 2021 -2, 2022 -6, 2024 -9) | source change, natural-person rows (see snapshot page) |
| Distinct beneficiaries | 6,120 | 6,109 | same cause |
| Programme codes | 140 | 140 | match |
| YoY 2024 vs 2023 | -16.5% | -16.5% | match |
| RRF share | 84.3% | 84.3% | match |
| `REPUBBLICA ITALIANA*` | 507 rows, €92.57bn | 507 rows, €92.57bn | match |
| Unassigned NUTS2 | 1,917 rows, €25.28bn | 1,917 rows, €25.28bn | match |
| `Italia` NUTS2 | 16,761 rows, €56.84bn | 16,757 rows, €56.84bn | same cause |
| Raw HHI | 0.7269 (older note) / 0.7268 (recomputed) | 0.7268 | match at 4 decimals |
| Operational HHI | 0.0361 | 0.7268 | label change (below), not a real change |
| Top 10 share (operational) | 42.2% | 91.3% | label change (below) |

**Label change.** In the files re-published on 2026-11-26 every year uses the same `tipo_beneficiario` taxonomy (`Member States`, `Regions-Provinces Member States`, `Other public bodies`, `EU decentralised agencies`, `Private Persons`, ...) and three columns were added (`is_rrf`, `call_id`, `project_id`). In the report's data only 2024 still carried the older labels (`Member States and national agencies`, `Public Bodies`, ...). The measures `Funding Concentration HHI Excl Member States` and the Top 10 variants test only the label `Member States and national agencies`; in the published snapshot it matched `REPUBBLICA ITALIANA*` through its 2024 rows (beneficiary-level exclusion), which is why 0.0361 was correct. In the current files the label does not exist: **a refresh against them would silently turn the operational HHI into the raw HHI (about 0.73) and the Top 10 share into 91%**. With the same formula and the new labels it is 0.0359 (`Member States` only) or 0.0363 (also excluding `Regions-Provinces Member States`). The measures were not edited; the proposed fix and fail-closed control are in `scripts/tipo_beneficiario_map.csv` and `scripts/check_tipo_labels.py` (status of every label: PROPOSED, not approved).

**Natural persons.** In the report's data 2020-2023 natural persons appear under the anonymised label required by Article 38(7) of the Financial Regulation, and 2024 shows named individuals (42 grants, 31 beneficiaries when the public Grant Explorer is filtered on `Persone fisiche` and 2024). The current files have 33 such 2024 rows (-9), and the 12 `Ex staff member and other NUP` rows of 2020-2022 are gone: the source is already withdrawing these records. The names of the 31 people are still visible in the published report.

## Model update to the re-published files (2026-11-27)

The Power BI model was refreshed on a working copy of the `.pbix` against the files re-published on 2026-11-26; the published report was not touched. Decisions taken the same day: regions and provinces are part of the operational HHI (option A); the `tipo_beneficiario` mapping is approved only after a semantic check of each label against the data; natural persons are not pseudonymised one by one but merged into a single aggregate entry.

| Change | Where |
|---|---|
| `Tipo_Map` query (label -> class, status APPROVED/RETIRED) | `powerquery/Tipo_Map.m`, `scripts/tipo_beneficiario_map.csv` |
| Fail-closed step `ControlloTipi`: the refresh errors on a label not APPROVED | `powerquery/Fact_Grants.m` (tested: against the old cached preview the refresh failed naming the four retired labels) |
| `tipo_classe`, Italian labels from the map; `Dim_Beneficiario[tipo_classe]` | `powerquery/Fact_Grants.m`, `powerquery/Dimensions.m` |
| Natural persons: one aggregate entry; city, NUTS2, VAT number, grant object, place of action and dates removed | `powerquery/Fact_Grants.m` |
| Operational HHI / Top 10 by class `MEMBER_STATE_LEVEL`, with an explicit error while a label has no class | `dax/Advanced_KPIs.dax` |
| Page 3 chart filter on `Dim_Beneficiario[tipo_classe]`; Grant Explorer page filter excludes `NATURAL_PERSON`; text boxes on pages 1 and 7 | report |

| KPI | Value in the updated report | Independent SQL |
|---|---|---|
| Grants | 40,423 | 40,423 |
| Distinct beneficiaries | 6,083 | 6,083 |
| Operational HHI | 0.0359 | 0.0359 |
| Top 10 share (operational) | 42.1% | 42.05% |
| RRF share / YoY | 84.3% / -16.5% | 84.31% / -16.5% |
| Non-assigned NUTS2 | €25.29bn | €25.29bn |

Differences explained: beneficiaries 6,109 -> 6,083 (26 named persons merged into one entry); the Grant Explorer page shows 40,062 grants and 6,082 beneficiaries because it excludes the natural-person entry; the Top 10 chart groups by `beneficiario_display`, which merges two name variants of the Italian development cooperation agency, so its tenth bar differs from a ranking by raw name (the SQL share ranks by raw name); the live `Top 10 Beneficiaries Share Excl Member States` measure showed blank on the card after the refresh and was rewritten to be self-contained.

## Checks status

| Check | Status |
|---|---|
| KPIs recomputed from the five re-published parquet files (`scripts/run_validation.py`) | done 2026-11-27: 31 checks, 0 DIFF |
| Model refreshed and measures applied on the working copy in Power BI Desktop | done 2026-11-27; the seven pages were reviewed on screen |
| Fail-closed control, Power Query layer | done (refresh failed on unapproved labels); the DAX layer returns an error while a class is missing and was **not** exercised with a simulated unknown label |
| Fail-closed control, preflight script | done on the current files and on a simulated retired label (exit 1) |
| `Import_DAX_Measures.csx` on an empty model (TE2 2.28.0, command line) | done; folder picker, `FTS_DAX_DIR` inheritance and deployment on the updated model **not tested** |
| Masking of natural persons in the updated report | done; the report was republished on 2026-11-27 and the public link was checked in a clean browser session: all 7 pages show the updated KPIs and no personal names |
| Privacy audit of the working copy (all 7 pages: slicers, tooltips, drill-through, export, underlying data) | done 2026-11-27: no names, VAT, grant object, place of action, dates, city or NUTS2 for natural persons in the model; no tooltip or drill-through pages; "Persone fisiche" excluded from the Beneficiary Intelligence and Grant Explorer slicers; end-user data export disabled in report settings |
| Filter and cross-filter behaviour, pages 3 and 6 | done 2026-11-27: row selection updates cards and summary text on page 6 and returns to 40,062 / 6,082 when cleared; Top 10 chart and cards on page 3 respond to the year and type slicers |
| New screenshots and PDF (copied into `assets/screenshots` and `reports`; previous versions backed up locally) | generated from the updated report 2026-11-27, republished the same day on the existing report (same Publish to web URL); text and images checked for 40,423 / 6,083 / 0.0359 / 42.1% / 84.3% (page 6: 40,062 / 6,082) |

Note on 6,083: it is the count of distinct beneficiaries **after privacy aggregation** (natural persons collapsed into one entry), not the raw source count (6,109). Page 6 excludes natural persons, hence 6,082. The beneficiary card on page 3 displays "6K" because of number formatting.
| FTS reuse licence | inferred from the Commission legal notice (CC BY 4.0 unless otherwise stated); no FTS-specific statement found |
| DataCivicLab brand authorization | not found; logo files excluded from the repository |
