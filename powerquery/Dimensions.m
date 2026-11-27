// ============================================================
// Dimension queries — FTS EU Grants
// Each block below is a separate Power Query. In Power BI Desktop,
// create each one as a *Reference* of Fact_Grants (Home → Reference),
// not a Duplicate — this keeps the dimensions as thin, distinct-value
// projections instead of full copies of the fact table.
// ============================================================

// ---- Dim_Programma ----
// ROOT CAUSE FIX #2 (see docs/QA_Data_Validation.md — supersedes the
// case-normalization fix below for this table): even after grouping on a
// case-normalized nome_programma key, near-identical program names with the
// same leading program code but different trailing punctuation (e.g.
// "CODE (incl. Technical Assistance)" vs "CODE (incl - Technical
// Assistance)") still produced separate dimension rows — visible as
// duplicate bars ("European Recovery...", "Neighbourhood...") in the Top
// Programmi visuals. Fix: group by programma_code — the token before the
// first space in nome_programma, extracted once on Fact_Grants
// (Fact_Grants[programma_code], see powerquery/Fact_Grants.m) — instead of
// by nome_programma. programma_code is the true stable business key; punctuation
// variation in the free-text tail of nome_programma no longer creates
// separate rows. Result: 149 -> 140 rows.
let
    Origine = Fact_Grants,
    Colonne = Table.SelectColumns(Origine, {"nome_programma", "categoria_programma", "dipartimento_responsabile"}),
    AddProgrammaCode = Table.AddColumn(Colonne, "programma_code", each Text.BeforeDelimiter([nome_programma], " "), type text),
    Raggruppato = Table.Group(AddProgrammaCode, {"programma_code"}, {
        {"nome_programma_canonical", each List.First(List.Sort(List.RemoveNulls([nome_programma]))), type text},
        {"categoria_programma", each List.First(List.RemoveNulls([categoria_programma]), null), type text},
        {"dipartimento_responsabile", each List.First(List.RemoveNulls([dipartimento_responsabile]), null), type text}
    }),
    // Program Display Clean strips the "programma_code - " prefix (code,
    // space, dash, space) from nome_programma_canonical, leaving just the
    // human-readable program name for axis/legend labels
    // (e.g. "European Recovery and Resilience Facility"). Splitting on the
    // 3-character " - " delimiter (not a single space) matters: nome_programma
    // is formatted as "CODE - Name", and stripping only up to the first plain
    // space would leave a stray leading "- " on the display label.
    ConDisplayClean = Table.AddColumn(Raggruppato, "Program Display Clean", each
        let
            FullName = [nome_programma_canonical],
            SepPos = Text.PositionOf(FullName, " - ")
        in
            if SepPos = -1 then FullName else Text.Trim(Text.Range(FullName, SepPos + 3)),
        type text
    )
in
    ConDisplayClean

// ---- Dim_TipoBeneficiario ----
// Etichetta italiana e classe arrivano da Tipo_Map (stessa fonte di Fact_Grants): niente piu' catena if/else con etichette hardcoded.
let
    Origine = Fact_Grants,
    Colonne = Table.SelectColumns(Origine, {"tipo_beneficiario", "tipo_beneficiario_it", "tipo_classe", "tipo_ente", "flag_no_profit", "flag_ong"}),
    ConChiave = Table.AddColumn(Colonne, "ChiaveTipo", each Text.Lower(Text.Trim([tipo_beneficiario])), type text),
    Raggruppato = Table.Group(ConChiave, {"ChiaveTipo"}, {
        {"tipo_beneficiario", each let m = List.Mode(_[tipo_beneficiario]) in if m <> null then m else List.First(_[tipo_beneficiario]), type text},
        {"tipo_beneficiario_it", each List.First(_[tipo_beneficiario_it]), type text},
        {"tipo_classe", each List.First(_[tipo_classe]), type text},
        {"tipo_ente", each let m = List.Mode(_[tipo_ente]) in if m <> null then m else List.First(_[tipo_ente]), type text},
        {"flag_no_profit", each let m = List.Mode(_[flag_no_profit]) in if m <> null then m else List.First(_[flag_no_profit]), type text},
        {"flag_ong", each let m = List.Mode(_[flag_ong]) in if m <> null then m else List.First(_[flag_ong]), type text}
    }),
    SenzaChiave = Table.RemoveColumns(Raggruppato, {"ChiaveTipo"})
in
    SenzaChiave

// ---- Dim_Geografia ----
// ROOT CAUSE FIX: same case-sensitivity issue on beneficiario_citta. nuts2
// is deliberately kept here (deterministically aggregated) for completeness,
// but NUTS2 reporting visuals (Geographic Distribution, Grant Explorer)
// should use Fact_Grants[nuts2] directly rather than Dim_Geografia[nuts2] —
// beneficiario_citta is not a clean functional-dependency key for nuts2
// (a handful of cities map to more than one nuts2 code in the source).
let
    Origine = Fact_Grants,
    Colonne = Table.SelectColumns(Origine, {"beneficiario_citta", "paese_beneficiario", "nuts2", "zona_geografica"}),
    ConChiave = Table.AddColumn(Colonne, "ChiaveCitta", each Text.Lower(Text.Trim([beneficiario_citta])), type text),
    Raggruppato = Table.Group(ConChiave, {"ChiaveCitta"}, {
        {"beneficiario_citta", each let m = List.Mode(_[beneficiario_citta]) in if m <> null then m else List.First(_[beneficiario_citta]), type text},
        {"paese_beneficiario", each List.First(List.RemoveNulls(_[paese_beneficiario]), null), type text},
        {"nuts2", each let m = List.Mode(_[nuts2]) in if m <> null then m else List.First(List.RemoveNulls(_[nuts2]), null), type text},
        {"zona_geografica", each List.First(List.RemoveNulls(_[zona_geografica]), null), type text}
    }),
    SenzaDuplicati = Table.RemoveColumns(Raggruppato, {"ChiaveCitta"})
in
    SenzaDuplicati

// ---- Dim_Beneficiario ----
// Dim_Beneficiario - versione remediation 27/11/2026. Aggiunge tipo_classe: un beneficiario e' di classe MEMBER_STATE_LEVEL
// se almeno una sua riga lo e' (stessa semantica "any row" delle misure HHI/Top 10 operative); il filtro del grafico
// Top 10 Beneficiari usa questa colonna al posto dell'etichetta testuale.
let
    Origine = Fact_Grants,
    Colonne = Table.SelectColumns(Origine, {"beneficiario_nome", "beneficiario_display", "tipo_beneficiario", "tipo_beneficiario_it", "tipo_classe", "tipo_ente", "flag_ong", "flag_no_profit"}),
    ConChiave = Table.AddColumn(Colonne, "ChiaveBeneficiario", each Text.Lower(Text.Trim([beneficiario_nome])), type text),
    Raggruppato = Table.Group(ConChiave, {"ChiaveBeneficiario"}, {
        {"beneficiario_nome", each let m = List.Mode(_[beneficiario_nome]) in if m <> null then m else List.First(_[beneficiario_nome]), type text},
        {"beneficiario_display", each List.First(List.RemoveNulls(_[beneficiario_display]), null), type text},
        {"tipo_beneficiario", each List.First(List.RemoveNulls(_[tipo_beneficiario]), null), type text},
        {"tipo_beneficiario_it", each List.First(List.RemoveNulls(_[tipo_beneficiario_it]), null), type text},
        {"tipo_classe", each if List.Contains(_[tipo_classe], "MEMBER_STATE_LEVEL") then "MEMBER_STATE_LEVEL" else List.First(List.RemoveNulls(_[tipo_classe]), null), type text},
        {"tipo_ente", each List.First(List.RemoveNulls(_[tipo_ente]), null), type text},
        {"flag_ong", each List.First(List.RemoveNulls(_[flag_ong]), null), type text},
        {"flag_no_profit", each List.First(List.RemoveNulls(_[flag_no_profit]), null), type text}
    }),
    SenzaDuplicati = Table.RemoveColumns(Raggruppato, {"ChiaveBeneficiario"})
in
    SenzaDuplicati

// ---- Dim_Anno ----
// Standalone query (not a reference of Fact_Grants): generates the
// 2020-2024 year range independently so the relationship survives
// even if a given year has zero rows in the fact table.
let
    Anni = {2020..2024},
    Tabella = Table.FromList(Anni, Splitter.SplitByNothing(), {"anno"}),
    TipoCorretto = Table.TransformColumnTypes(Tabella, {{"anno", Int64.Type}})
in
    TipoCorretto
