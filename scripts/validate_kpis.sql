-- ====================================================================
-- validate_kpis.sql - FTS EU Grants
--
-- Independent re-computation of the public KPIs directly from the five
-- annual parquet files (2020-2024) published by DataCivicLab, using the
-- same definitions as the Power BI model (powerquery/Fact_Grants.m,
-- dax/Core_Measures.dax, dax/Advanced_KPIs.dax).
--
-- It does NOT read the .pbix and does NOT change anything. It only reads.
--
-- Run (DuckDB >= 1.0, network access to storage.googleapis.com needed):
--     duckdb -init scripts/validate_kpis.sql          (CLI)
--   or
--     python -c "import duckdb; duckdb.sql(open('scripts/validate_kpis.sql').read())"
--   (the last SELECT statements print the result tables)
--
-- To run on local copies, replace the list of URLs in `src` with local paths.
--
-- STATUS: updated 2026-11-27 after the remediation of the Power BI model on the
-- parquet files republished by DataCivicLab on 2026-11-26. Expected values are
-- those verified in the report (see docs/QA_Data_Validation.md); the figures of
-- the 2026-10-29 snapshot are kept in docs/Data_Snapshot.md.
--
-- Definitions mirrored from the model (see comments for the source):
--   * blanks in beneficiario_nome -> 'Non indicato'; control characters removed
--     (Text.Clean). Beneficiary distinctness is case-insensitive, like DAX
--     DISTINCTCOUNT. Text.Proper and the SRL/SPA replacements only change
--     letter case/spelling of the same name, so they do not affect distinct
--     counts or shares.
--   * categoria_programma: same ordered rules as Fact_Grants.m (first match wins)
--   * programma_code: token before the first space of nome_programma
--   * tipo_beneficiario -> class as in scripts/tipo_beneficiario_map.csv
--     (OPERATIONAL, MEMBER_STATE_LEVEL, SUBNATIONAL_PUBLIC, NATURAL_PERSON).
--   * natural persons (class NATURAL_PERSON) are merged into the single label
--     'Persone fisiche (aggregato)' and lose city and NUTS2, as in Fact_Grants.m.
--   * HHI: share = beneficiary amount / total amount, summed squared.
--     Operational HHI excludes every beneficiary with at least one row of class
--     MEMBER_STATE_LEVEL and uses the remaining total as denominator.
--     Regions and provinces (SUBNATIONAL_PUBLIC) are included (decision 2026-11-27).
--   * YoY: MAX(anno) vs MAX(anno) - 1
-- ====================================================================

INSTALL httpfs;
LOAD httpfs;

CREATE OR REPLACE TEMP VIEW src AS
SELECT *
FROM read_parquet([
    'https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/2020/fts_eu_grants_2020_clean.parquet',
    'https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/2021/fts_eu_grants_2021_clean.parquet',
    'https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/2022/fts_eu_grants_2022_clean.parquet',
    'https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/2023/fts_eu_grants_2023_clean.parquet',
    'https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/2024/fts_eu_grants_2024_clean.parquet'
], union_by_name = true);

CREATE OR REPLACE TEMP VIEW fact AS
SELECT
    CAST(anno AS INTEGER)                                            AS anno,
    CASE WHEN lower(trim(tipo_beneficiario)) IN ('private persons', 'ex staff member and other nup') THEN 'Persone fisiche (aggregato)'
         ELSE regexp_replace(coalesce(nullif(beneficiario_nome, ''), 'Non indicato'), '[\x00-\x1F\x7F]', '', 'g') END AS nome,
    CASE WHEN lower(trim(tipo_beneficiario)) IN ('private persons', 'ex staff member and other nup') THEN 'persone fisiche (aggregato)'
         ELSE lower(regexp_replace(coalesce(nullif(beneficiario_nome, ''), 'Non indicato'), '[\x00-\x1F\x7F]', '', 'g')) END AS ben_key,
    coalesce(nullif(tipo_beneficiario, ''), 'Non specificato')       AS tipo,
    -- DAX TRIM: removes leading/trailing spaces AND collapses inner runs; "=" is case-insensitive
    lower(regexp_replace(trim(coalesce(nullif(tipo_beneficiario, ''), 'Non specificato')), ' +', ' ')) AS tipo_norm,
    coalesce(nullif(nome_programma, ''), 'Non specificato')          AS programma,
    split_part(coalesce(nullif(nome_programma, ''), 'Non specificato'), ' ', 1) AS programma_code,
    CASE
        WHEN lower(trim(tipo_beneficiario)) IN ('private persons', 'ex staff member and other nup') THEN 'Non attribuito a NUTS2'
        WHEN coalesce(nullif(nuts2, ''), '-') = '-'                  THEN 'Non attribuito a NUTS2'
        WHEN nuts2 = 'Valle d''Aosta/Vallee d''Aoste'                THEN 'Valle d''Aosta/Vallée d''Aoste'
        ELSE nuts2
    END                                                              AS nuts2,
    CASE WHEN lower(trim(tipo_beneficiario)) IN ('private persons', 'ex staff member and other nup') THEN 'Non dichiarata'
         ELSE coalesce(nullif(nullif(beneficiario_citta, ''), '-'), 'Non dichiarata') END AS citta,
    CASE lower(regexp_replace(trim(coalesce(nullif(tipo_beneficiario, ''), 'Non specificato')), ' +', ' '))
        WHEN 'member states' THEN 'MEMBER_STATE_LEVEL' WHEN 'member states and national agencies' THEN 'MEMBER_STATE_LEVEL'
        WHEN 'regions-provinces member states' THEN 'SUBNATIONAL_PUBLIC'
        WHEN 'private persons' THEN 'NATURAL_PERSON' WHEN 'ex staff member and other nup' THEN 'NATURAL_PERSON'
        WHEN 'private companies' THEN 'OPERATIONAL' WHEN 'other public bodies' THEN 'OPERATIONAL' WHEN 'public bodies' THEN 'OPERATIONAL'
        WHEN 'international organisations' THEN 'OPERATIONAL' WHEN 'eu decentralised agencies' THEN 'OPERATIONAL'
        WHEN 'ec departments and other eu entities' THEN 'OPERATIONAL'
        ELSE 'SCONOSCIUTA' END                                           AS classe,
    TRY_CAST(importo_contrattato AS DOUBLE)                          AS importo,
    CASE
        WHEN p ILIKE '%Recovery and Resilience%'                     THEN 'Ripresa e resilienza'
        WHEN p ILIKE '%Horizon%'                                     THEN 'Ricerca (Horizon)'
        WHEN p ILIKE '%Erasmus%'                                     THEN 'Istruzione (Erasmus+)'
        WHEN p ILIKE '%Digital Europe%'                              THEN 'Digitale'
        WHEN p ILIKE '%Creative Europe%' OR p ILIKE '%Culture%'      THEN 'Cultura'
        WHEN p ILIKE '%LIFE%'                                        THEN 'Ambiente (LIFE)'
        WHEN p ILIKE '%CERV%' OR p ILIKE '%Citizens%'                THEN 'Cittadinanza'
        WHEN p ILIKE '%Health%' OR p ILIKE '%EU4H%'                  THEN 'Salute'
        WHEN p ILIKE '%Humanitarian%'                                THEN 'Aiuti umanitari'
        WHEN p ILIKE '%Migration%' OR p ILIKE '%AMIF%'               THEN 'Migrazione'
        WHEN p ILIKE '%Connecting Europe Facility%'                  THEN 'Infrastrutture (CEF)'
        WHEN p ILIKE '%Defence Fund%'                                THEN 'Difesa'
        WHEN p ILIKE '%Research Fund%' OR p ILIKE '%RFCS%'           THEN 'Ricerca carbone/acciaio'
        ELSE 'Altri programmi'
    END                                                              AS categoria
FROM (
    SELECT *, coalesce(nullif(nome_programma, ''), 'Non specificato') AS p
    FROM src
);

-- --------------------------------------------------------------------
-- Building blocks
-- --------------------------------------------------------------------
CREATE OR REPLACE TEMP VIEW tot AS
SELECT sum(importo) AS importo, count(*) AS righe FROM fact;

CREATE OR REPLACE TEMP VIEW ben AS
SELECT
    ben_key,
    sum(importo)                                                     AS importo,
    bool_or(classe = 'MEMBER_STATE_LEVEL')                           AS is_member_state,
    bool_or(classe IN ('MEMBER_STATE_LEVEL', 'SUBNATIONAL_PUBLIC'))  AS ms_new
FROM fact
GROUP BY ben_key;

CREATE OR REPLACE TEMP VIEW anno_tot AS
SELECT anno, sum(importo) AS importo FROM fact GROUP BY anno;

-- --------------------------------------------------------------------
-- KPI check table: value from the parquet files vs value shown by the
-- report / documented in docs/. tol = absolute tolerance on the value
-- as computed here (already rounded to the precision the report shows).
-- --------------------------------------------------------------------
CREATE OR REPLACE TEMP TABLE checks AS
WITH calc AS (
    -- sev: KPI   = public figure of the report, a DIFF fails the run
    --      PROBE = checks that the SQL assumptions hold on the data, a DIFF fails the run
    --      INFO  = historical / alternative figure, a DIFF is printed but does not fail the run
    SELECT 10 AS ord, 'KPI' AS sev, 'righe (grant)' AS kpi, CAST((SELECT righe FROM tot) AS DOUBLE) AS valore, 40423.0 AS atteso, 0.0 AS tol, 'Numero Grant' AS fonte_atteso
    UNION ALL SELECT 20, 'KPI', 'importo totale (mld EUR)',
        round((SELECT importo FROM tot) / 1e9, 1), 108.6, 0.001, 'KPI card Executive Summary'
    UNION ALL SELECT 30, 'KPI', 'beneficiari univoci (case-insensitive)',
        CAST((SELECT count(DISTINCT ben_key) FROM fact) AS DOUBLE), 6083, 0, 'Numero Beneficiari Univoci / Dim_Beneficiario (persone fisiche = 1 voce)'
    UNION ALL SELECT 31, 'INFO', 'beneficiari distinti (case-sensitive, nome pulito)',
        CAST((SELECT count(DISTINCT nome) FROM fact) AS DOUBLE), 6083, 0, 'uguale al conteggio case-insensitive'
    UNION ALL SELECT 40, 'KPI', 'programmi (programma_code distinti, case-insensitive)',
        CAST((SELECT count(DISTINCT lower(programma_code)) FROM fact) AS DOUBLE), 140, 0, 'Program Count (DISTINCTCOUNT)'
    UNION ALL SELECT 41, 'INFO', 'programmi (programma_code distinti, case-sensitive)',
        CAST((SELECT count(DISTINCT programma_code) FROM fact) AS DOUBLE), 140, 0, 'Dim_Programma (140 righe, Table.Group e'' case-sensitive)'
    UNION ALL SELECT 50, 'KPI', 'anno minimo', CAST((SELECT min(anno) FROM fact) AS DOUBLE), 2020, 0, 'copertura'
    UNION ALL SELECT 51, 'KPI', 'anno massimo', CAST((SELECT max(anno) FROM fact) AS DOUBLE), 2024, 0, 'copertura'
    UNION ALL SELECT 60, 'KPI', 'importo 2023 (mld EUR)',
        round((SELECT importo FROM anno_tot WHERE anno = 2023) / 1e9, 2), 27.86, 0.005, 'docs/Methodology.md'
    UNION ALL SELECT 61, 'KPI', 'importo 2024 (mld EUR)',
        round((SELECT importo FROM anno_tot WHERE anno = 2024) / 1e9, 2), 23.26, 0.005, 'docs/Methodology.md'
    UNION ALL SELECT 62, 'KPI', 'variazione YoY (%) = ultimo anno vs precedente',
        round(100.0 * ((SELECT importo FROM anno_tot WHERE anno = (SELECT max(anno) FROM fact))
                     - (SELECT importo FROM anno_tot WHERE anno = (SELECT max(anno) FROM fact) - 1))
              / (SELECT importo FROM anno_tot WHERE anno = (SELECT max(anno) FROM fact) - 1), 1), -16.5, 0.05, 'Variazione YoY % (KPI card)'
    UNION ALL SELECT 70, 'KPI', 'quota Ripresa e resilienza (% importo)',
        round(100.0 * (SELECT sum(importo) FROM fact WHERE categoria = 'Ripresa e resilienza') / (SELECT importo FROM tot), 1), 84.3, 0.05, 'Mix di Finanziamento (donut)'
    UNION ALL SELECT 80, 'KPI', 'HHI grezzo (tutti i beneficiari)',
        round((SELECT sum(power(importo / (SELECT sum(importo) FROM ben), 2)) FROM ben), 4), 0.7268, 0.00005, 'Funding Concentration HHI'
    UNION ALL SELECT 81, 'KPI', 'HHI operativo (escl. classe MEMBER_STATE_LEVEL; regioni incluse)',
        round((SELECT sum(power(importo / (SELECT sum(importo) FROM ben WHERE NOT is_member_state), 2))
               FROM ben WHERE NOT is_member_state), 4), 0.0359, 0.00005, 'HHI operativo (KPI card)'
    UNION ALL SELECT 90, 'KPI', 'REPUBBLICA ITALIANA*: righe',
        CAST((SELECT count(*) FROM fact WHERE ben_key = 'repubblica italiana* republique italienne italian republic') AS DOUBLE), 507, 0, 'docs/Methodology.md'
    UNION ALL SELECT 91, 'KPI', 'REPUBBLICA ITALIANA*: importo (mld EUR)',
        round((SELECT sum(importo) FROM fact WHERE ben_key = 'repubblica italiana* republique italienne italian republic') / 1e9, 2), 92.57, 0.005, 'docs/Methodology.md'
    UNION ALL SELECT 92, 'KPI', 'RRF a livello Stato membro: righe',
        CAST((SELECT count(*) FROM fact WHERE categoria = 'Ripresa e resilienza' AND classe = 'MEMBER_STATE_LEVEL') AS DOUBLE), 6, 0, 'docs/Methodology.md'
    UNION ALL SELECT 93, 'KPI', 'RRF a livello Stato membro: importo (mld EUR)',
        round((SELECT sum(importo) FROM fact WHERE categoria = 'Ripresa e resilienza' AND classe = 'MEMBER_STATE_LEVEL') / 1e9, 2), 91.58, 0.005, 'docs/Methodology.md'
    UNION ALL SELECT 100, 'KPI', 'nuts2 = Italia: righe',
        CAST((SELECT count(*) FROM fact WHERE nuts2 = 'Italia') AS DOUBLE), 16680, 0, 'docs/Methodology.md'
    UNION ALL SELECT 101, 'KPI', 'nuts2 = Italia: importo (mld EUR)',
        round((SELECT sum(importo) FROM fact WHERE nuts2 = 'Italia') / 1e9, 2), 56.84, 0.005, 'docs/Methodology.md'
    UNION ALL SELECT 102, 'KPI', 'nuts2 non attribuito: righe',
        CAST((SELECT count(*) FROM fact WHERE nuts2 = 'Non attribuito a NUTS2') AS DOUBLE), 2263, 0, 'docs/QA_Data_Validation.md (include 361 righe di persone fisiche)'
    UNION ALL SELECT 103, 'KPI', 'nuts2 non attribuito: importo (mld EUR)',
        round((SELECT sum(importo) FROM fact WHERE nuts2 = 'Non attribuito a NUTS2') / 1e9, 2), 25.29, 0.005, 'docs/Methodology.md'
    UNION ALL SELECT 110, 'KPI', 'beneficiari mascherati (% righe)',
        round(100.0 * (SELECT count(*) FROM fact WHERE nome = '*****') / (SELECT righe FROM tot), 2), 0, 0, '% Beneficiari Mascherati'
    -- Diagnostics for the FTS label change (labels used by the DAX measures vs labels in the current files).
    -- These do NOT redefine any KPI: they only show what the same formulas would return with the new labels.
    UNION ALL SELECT 82, 'INFO', 'HHI operativo alternativo B: escluse anche le regioni e province',
        round((SELECT sum(power(importo / (SELECT sum(importo) FROM ben WHERE NOT ms_new), 2))
               FROM ben WHERE NOT ms_new), 4), 0.0363, 0.00005, 'alternativa non adottata (decisione 27/11/2026: opzione A)'
    UNION ALL SELECT 94, 'INFO', 'RRF su "member states" (etichetta aggiornata): righe',
        CAST((SELECT count(*) FROM fact WHERE categoria = 'Ripresa e resilienza' AND tipo_norm = 'member states') AS DOUBLE), 6, 0, 'docs/Methodology.md'
    -- Assumption probes: the SQL equals the model only if these are all 0
    UNION ALL SELECT 200, 'PROBE', 'nomi beneficiario con spazi iniziali/finali (M non fa Trim sul nome)',
        CAST((SELECT count(*) FROM src WHERE beneficiario_nome <> trim(beneficiario_nome)) AS DOUBLE), 0, 0, 'Dim_Beneficiario raggruppa su Trim, Fact no'
    UNION ALL SELECT 201, 'PROBE', 'nomi beneficiario con caratteri di controllo C1/NBSP (Text.Clean non replicabile con certezza)',
        CAST((SELECT count(*) FROM src WHERE regexp_matches(beneficiario_nome, '[\x80-\x9F\xA0]')) AS DOUBLE), 0, 0, 'Fact_Grants.m Cleaned Text'
    UNION ALL SELECT 202, 'PROBE', 'tipo_beneficiario con spazi iniziali/finali/doppi',
        CAST((SELECT count(*) FROM src WHERE tipo_beneficiario ~ '  ' OR tipo_beneficiario <> trim(tipo_beneficiario)) AS DOUBLE), 0, 0, 'DAX TRIM(...)'
    UNION ALL SELECT 203, 'PROBE', 'beneficiari: distinti con trim meno distinti senza trim',
        CAST((SELECT count(DISTINCT lower(trim(nome))) - count(DISTINCT ben_key) FROM fact) AS DOUBLE), 0, 0, 'Dim_Beneficiario vs DISTINCTCOUNT(Fact)'
    UNION ALL SELECT 205, 'PROBE', 'righe con etichetta tipo_beneficiario senza classe approvata',
        CAST((SELECT count(*) FROM fact WHERE classe = 'SCONOSCIUTA') AS DOUBLE), 0, 0, 'controllo fail-closed (scripts/tipo_beneficiario_map.csv)'
    UNION ALL SELECT 204, 'INFO', 'righe con importo nullo (SUM le ignora, come SQL)',
        CAST((SELECT count(*) FROM fact WHERE importo IS NULL) AS DOUBLE), 106, 0, 'informativo'
)
SELECT
    ord, sev, kpi, valore, atteso, fonte_atteso,
    CASE WHEN abs(valore - atteso) <= tol THEN 'OK' ELSE 'DIFF' END AS esito
FROM calc;

-- 1) KPI checks (any DIFF must be explained before the numbers are called verified)
SELECT ord, sev, kpi, valore, atteso, esito, fonte_atteso FROM checks ORDER BY ord;

-- 2) Funding mix by category (the donut on the Executive Summary), with enough
--    decimals to see whether a share sits near a rounding boundary (e.g. 1.25%)
SELECT
    categoria,
    round(sum(importo) / 1e9, 4)                                     AS mld_eur,
    round(100.0 * sum(importo) / (SELECT importo FROM tot), 4)       AS quota_pct_4dec,
    round(100.0 * sum(importo) / (SELECT importo FROM tot), 1)       AS quota_pct_1dec
FROM fact
GROUP BY categoria
ORDER BY sum(importo) DESC;

-- 3) Totals by year (Funding Evolution page)
SELECT anno, count(*) AS righe, round(sum(importo) / 1e9, 4) AS mld_eur
FROM fact GROUP BY anno ORDER BY anno;

-- 4) Assumption checks behind programma_code and the model keys
SELECT
    count(*) FILTER (WHERE programma NOT LIKE '% %')                 AS programmi_senza_spazio,
    count(*) FILTER (WHERE importo IS NULL)                          AS righe_importo_nullo,
    count(*) FILTER (WHERE nome = 'Non indicato')                    AS beneficiari_non_indicati
FROM fact;
