# Data Dictionary — FTS EU Grants

## Fact_Grants

| Column | Type | Description | Usage |
|---|---|---|---|
| `anno` | Integer | FTS annual file year | Main time slicer and trend axis |
| `beneficiario_nome` | Text | Declared beneficiary name | Beneficiary analysis, ranking, detail table |
| `beneficiario_partita_iva` | Text | Fiscal identifier when available | Optional detail field |
| `flag_no_profit` | Text | No-profit flag from the source | Entity classification |
| `flag_ong` | Text | NGO flag from the source | Entity classification |
| `beneficiario_citta` | Text | Declared beneficiary city | Geographic distribution |
| `paese_beneficiario` | Text | Beneficiary country. In the current DataCivicLab clean extract this is always `Italy` | Scope validation and future-proofing |
| `nuts2` | Text | Declared NUTS2 area; missing/`-` values are labeled `Non attribuito a NUTS2` in Power Query. The source's unaccented spelling `Valle d'Aosta/Vallee d'Aoste` is normalized to `Valle d'Aosta/Vallée d'Aoste` (`NUTS2Normalizzato` step, right after `ChiaviPulite`) so the region isn't split into two slicer values — see `docs/Methodology.md#nuts2-label-normalization-valle-daosta` | Territorial grouping |
| `zona_geografica` | Text | Geographic area of the action/benefiting geography when declared, mostly populated for international/cooperation records | Caveat field, not the primary Italy geography |
| `luogo_azione` | Text | Place of action when declared | Optional detail/caveat field |
| `importo_contrattato` | Number | Contracted amount in euros | Primary funding metric |
| `importo_contrattato_stimato` | Number | Estimated contracted amount | Secondary metric |
| `importo_consumato_stimato` | Number | Estimated consumed amount | Consumption/trend comparison |
| `oggetto_contributo` | Text | Grant subject/description | Explorer detail |
| `dipartimento_responsabile` | Text | Responsible department | Programme analysis |
| `nome_programma` | Text | Original FTS programme name, raw format (`<code> - <Name>`) | Retained as a raw/detail field for the detail table; no longer the programme relationship key (see `programma_code`) |
| `programma_code` | Text | Stable programme code, the token before the first space in `nome_programma` (e.g. `2.2.21`) | Programme dimension key — joins to `Dim_Programma[programma_code]`. Introduced to fix near-duplicate `nome_programma` punctuation variants that were producing duplicate rows in `Dim_Programma` |
| `tipo_finanziamento` | Text | Funding type | Optional slicer/detail |
| `tipo_beneficiario` | Text | Original beneficiary type, English source values. Kept unchanged because DAX measures (e.g. `Funding Concentration HHI Excl Member States`) filter on its exact source strings | Beneficiary type dimension key |
| `tipo_beneficiario_it` | Text | Italian display label derived from `tipo_beneficiario` for report-facing slicers/visuals, so the dashboard is consistently in Italian | Beneficiary type slicer/labels |
| `data_inizio_progetto` | Date | Project start date when available | Duration measure |
| `data_fine_progetto` | Date | Project end date when available | Duration measure |
| `tipo_contratto` | Text | Contract type | Explorer detail |
| `tipo_gestione` | Text | Management type | Explorer detail |
| `categoria_programma` | Text | Derived programme category, Italian labels (including `Ripresa e resilienza` for RRF) | Executive grouping |
| `tipo_ente` | Text | Derived entity type | Beneficiary grouping |
| `fascia_importo` | Text | Derived amount band | Grant-size distribution |

## Dim_Programma

Grouped at **programme-code grain** (`programma_code`), not raw-name grain. Raw `nome_programma` contains near-duplicate values that share the same leading code but differ in trailing punctuation (e.g. `CODE (incl. Technical Assistance)` vs `CODE (incl - Technical Assistance)`); grouping directly on `nome_programma` produced duplicate rows/bars for the same programme. See `docs/QA_Data_Validation.md` ("Dim_Programma — Near-Duplicate Program Names") for the root-cause writeup. 140 rows.

| Column | Description |
|---|---|
| `programma_code` | Programme key. The token before the first space in `nome_programma` (e.g. `2.2.21`), derived on `Fact_Grants` and used as the join key to `Fact_Grants[programma_code]` |
| `nome_programma_canonical` | Most frequent raw `nome_programma` value per `programma_code` (deterministic selection), kept for reference/detail |
| `categoria_programma` | Derived programme category |
| `dipartimento_responsabile` | Responsible department attribute |
| `Program Display Clean` | Power Query column (not DAX). Strips the `<programma_code> - ` prefix from `nome_programma_canonical` for report-facing visuals (e.g. `2.2.21 - European Recovery and Resilience Facility` → `European Recovery and Resilience Facility`). Splits on the 3-character `" - "` delimiter, not a single space, so names with an internal dash are preserved correctly. Used on the Sintesi Esecutiva and Panorama dei Finanziamenti "Top Programmi" charts and on Grant Explorer's Programma column. |

## Dim_Beneficiario

One row per `beneficiario_nome` (6,083 rows after the 2026-11-27 update), added to give beneficiary-grain visuals (e.g. "Top 10 Beneficiari per Finanziamento" on Analisi Beneficiari) a proper dimension to join against instead of aggregating directly off `Fact_Grants` with a bespoke DAX measure — faster and easier to maintain with a plain measure + dimensional filter.

| Column | Description |
|---|---|
| `beneficiario_nome` | Beneficiary key, canonical raw name (case-insensitive dedup applied) |
| `beneficiario_display` | Cleaned display name (masked-suffix handling, casing normalization) |
| `tipo_beneficiario` | Original beneficiary type, English source values, used by DAX/dimensional filters |
| `tipo_beneficiario_it` | Italian display label for report-facing slicers/visuals |
| `tipo_ente` | Derived entity category |
| `flag_ong` | NGO flag |
| `flag_no_profit` | No-profit flag |

## Dim_TipoBeneficiario

| Column | Description |
|---|---|
| `tipo_beneficiario` | Original beneficiary type (English source values, used by DAX filters) |
| `tipo_beneficiario_it` | Italian display label for report-facing slicers/visuals |
| `tipo_ente` | Derived entity category for the dashboard |
| `flag_no_profit` | No-profit flag |
| `flag_ong` | NGO flag |

## Dim_Geografia

| Column | Description |
|---|---|
| `beneficiario_citta` | Declared beneficiary city |
| `paese_beneficiario` | Beneficiary country, retained to make the Italy scope explicit |
| `nuts2` | Declared NUTS2 area; includes `Non attribuito a NUTS2` for records without a usable NUTS2 value. Normalized in Power Query so `Valle d'Aosta/Vallée d'Aoste` has a single canonical spelling (see Methodology). **Caveat:** kept here for completeness, but `beneficiario_citta` is not strictly functionally dependent on `nuts2` in the source (a handful of cities map to more than one NUTS2 code) — NUTS2 reporting visuals should use `Fact_Grants[nuts2]` directly, not `Dim_Geografia[nuts2]` |
| `zona_geografica` | Action/benefiting geography when declared; not used as the primary Italy geography |

## Dim_Anno

| Column | Description |
|---|---|
| `anno` | FTS file year, 2020-2024 |

## Main Measures

| Measure | Description |
|---|---|
| `Importo Contrattato Totale` | Sum of contracted amount |
| `Importo Consumato Stimato` | Sum of estimated consumed amount |
| `Numero Grant` | Number of grant rows |
| `Numero Beneficiari Univoci` | Distinct count of beneficiary names |
| `Importo Medio per Grant` | Average contracted amount per grant |
| `Median Grant Amount` | Median grant amount |
| `Top 10 Beneficiaries Share` | Share of total funding captured by top 10 beneficiaries |
| `Funding Concentration HHI` | Herfindahl-style funding concentration by beneficiary |
| `Funding Concentration HHI Excl Member States` | Operational concentration index excluding Member State beneficiaries |
| `Program Diversity Index` | Diversity index across programmes |
| `Variazione YoY %` | Year-over-year growth |
