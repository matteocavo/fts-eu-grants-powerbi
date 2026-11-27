// Fact_Grants - aggiornato il 27/11/2026 sui parquet DataCivicLab ripubblicati il 26/11/2026.
// Novita' rispetto allo snapshot del 29/10/2026:
//  (1) ControlloTipi: il refresh FALLISCE se tipo_beneficiario contiene etichette non APPROVED in Tipo_Map (fail-closed);
//  (2) tipo_classe e tipo_beneficiario_it derivati da Tipo_Map (powerquery/Tipo_Map.m);
//  (3) privacy: le persone fisiche (classe NATURAL_PERSON) confluiscono in un'unica voce aggregata e perdono citta', NUTS2,
//      partita IVA, oggetto del contributo, luogo dell'azione e date. Importi, anno, programma e tipo restano.
let
    Anni = {2020..2024},

    fnCaricaAnno = (anno as number) as table =>
        let
            PercorsoRelativo =
                "dataciviclab-clean/fts_eu_grants/"
                & Number.ToText(anno)
                & "/fts_eu_grants_"
                & Number.ToText(anno)
                & "_clean.parquet",
            Bin = Web.Contents(
                "https://storage.googleapis.com",
                [RelativePath = PercorsoRelativo]
            ),
            Tbl = Parquet.Document(Bin)
        in
            Tbl,

    ListaTabelle = List.Transform(Anni, each fnCaricaAnno(_)),
    Unione = Table.Combine(ListaTabelle),

    TipiCorretti = Table.TransformColumnTypes(Unione, {
        {"anno", Int64.Type},
        {"beneficiario_nome", type text},
        {"beneficiario_partita_iva", type text},
        {"flag_no_profit", type text},
        {"flag_ong", type text},
        {"beneficiario_citta", type text},
        {"paese_beneficiario", type text},
        {"nuts2", type text},
        {"zona_geografica", type text},
        {"luogo_azione", type text},
        {"importo_contrattato", type number},
        {"importo_contrattato_stimato", type number},
        {"importo_consumato_stimato", type number},
        {"oggetto_contributo", type text},
        {"dipartimento_responsabile", type text},
        {"nome_programma", type text},
        {"tipo_finanziamento", type text},
        {"tipo_beneficiario", type text},
        {"data_inizio_progetto", type date},
        {"data_fine_progetto", type date},
        {"tipo_contratto", type text},
        {"tipo_gestione", type text}
    }),

    ColonneSelezionate = Table.SelectColumns(TipiCorretti, {
        "anno",
        "beneficiario_nome",
        "beneficiario_partita_iva",
        "flag_no_profit",
        "flag_ong",
        "beneficiario_citta",
        "paese_beneficiario",
        "nuts2",
        "zona_geografica",
        "luogo_azione",
        "importo_contrattato",
        "importo_contrattato_stimato",
        "importo_consumato_stimato",
        "oggetto_contributo",
        "dipartimento_responsabile",
        "nome_programma",
        "tipo_finanziamento",
        "tipo_beneficiario",
        "data_inizio_progetto",
        "data_fine_progetto",
        "tipo_contratto",
        "tipo_gestione"
    }),

    ChiaviPulite = Table.TransformColumns(ColonneSelezionate, {
        {"beneficiario_nome", each if _ = null or _ = "" then "Non indicato" else _, type text},
        {"beneficiario_citta", each if _ = null or _ = "" or _ = "-" then "Non dichiarata" else _, type text},
        {"paese_beneficiario", each if _ = null or _ = "" or _ = "-" then "Non dichiarato" else _, type text},
        {"nuts2", each if _ = null or _ = "" or _ = "-" then "Non attribuito a NUTS2" else _, type text},
        {"zona_geografica", each if _ = null or _ = "" or _ = "-" then "Non dichiarata" else _, type text},
        {"nome_programma", each if _ = null or _ = "" then "Non specificato" else _, type text},
        {"tipo_beneficiario", each if _ = null or _ = "" then "Non specificato" else _, type text}
    }),

    // === FAIL-CLOSED (PROPOSTA) =================================================
    // Se nei dati compare un tipo_beneficiario non presente in Tipo_Map con status APPROVED, il refresh
    // termina con errore: il report pubblicato resta quello precedente e nessun KPI viene ricalcolato in modo errato.
    NormTipo = (t as nullable text) as text => Text.Lower(Text.Combine(List.Select(Text.Split(Text.Trim(if t = null then "" else t), " "), each _ <> ""), " ")),
    TipiApprovati = Table.SelectRows(Tipo_Map, each [status] = "APPROVED")[tipo_norm],
    TipiNelDataset = List.Distinct(List.Transform(ChiaviPulite[tipo_beneficiario], NormTipo)),
    TipiNonApprovati = List.Difference(TipiNelDataset, TipiApprovati),
    ControlloTipi =
        if List.IsEmpty(TipiNonApprovati) then ChiaviPulite
        else error Error.Record(
            "Controllo fail-closed tipo_beneficiario",
            "Etichette non riconosciute o non approvate: " & Text.Combine(TipiNonApprovati, "; ") & ". Aggiornare e far approvare Tipo_Map prima del refresh.",
            TipiNonApprovati),
    // classe e etichetta italiana derivate dalla mappa (sostituiscono la catena if/else hardcoded)
    ClasseRec = Record.FromList(Tipo_Map[class], Tipo_Map[tipo_norm]),
    LabelRec = Record.FromList(Tipo_Map[label_it], Tipo_Map[tipo_norm]),
    ConClasse = Table.AddColumn(ControlloTipi, "tipo_classe", each Record.Field(ClasseRec, NormTipo([tipo_beneficiario])), type text),

    // NUTS2 normalization — the source parquet carries two spellings for the
    // Valle d'Aosta/Vallée d'Aoste NUTS2 code (one missing the French accent
    // on "Vallée"). Both refer to the same region; without this step Power BI
    // treats them as two distinct slicer values with split totals. This is a
    // spelling/encoding fix only, not a semantic recode.
    NUTS2Normalizzato = Table.TransformColumns(ConClasse, {
        {"nuts2", each if _ = "Valle d'Aosta/Vallee d'Aoste" then "Valle d'Aosta/Vallée d'Aoste" else _, type text}
    }),

    AggCategoriaProgramma = Table.AddColumn(NUTS2Normalizzato, "categoria_programma", each
        let p = [nome_programma] in
            if Text.Contains(p, "Recovery and Resilience", Comparer.OrdinalIgnoreCase) then "Ripresa e resilienza"
            else if Text.Contains(p, "Horizon", Comparer.OrdinalIgnoreCase) then "Ricerca (Horizon)"
            else if Text.Contains(p, "Erasmus", Comparer.OrdinalIgnoreCase) then "Istruzione (Erasmus+)"
            else if Text.Contains(p, "Digital Europe", Comparer.OrdinalIgnoreCase) then "Digitale"
            else if Text.Contains(p, "Creative Europe", Comparer.OrdinalIgnoreCase) or Text.Contains(p, "Culture", Comparer.OrdinalIgnoreCase) then "Cultura"
            else if Text.Contains(p, "LIFE", Comparer.OrdinalIgnoreCase) then "Ambiente (LIFE)"
            else if Text.Contains(p, "CERV", Comparer.OrdinalIgnoreCase) or Text.Contains(p, "Citizens", Comparer.OrdinalIgnoreCase) then "Cittadinanza"
            else if Text.Contains(p, "Health", Comparer.OrdinalIgnoreCase) or Text.Contains(p, "EU4H", Comparer.OrdinalIgnoreCase) then "Salute"
            else if Text.Contains(p, "Humanitarian", Comparer.OrdinalIgnoreCase) then "Aiuti umanitari"
            else if Text.Contains(p, "Migration", Comparer.OrdinalIgnoreCase) or Text.Contains(p, "AMIF", Comparer.OrdinalIgnoreCase) then "Migrazione"
            else if Text.Contains(p, "Connecting Europe Facility", Comparer.OrdinalIgnoreCase) then "Infrastrutture (CEF)"
            else if Text.Contains(p, "Defence Fund", Comparer.OrdinalIgnoreCase) then "Difesa"
            else if Text.Contains(p, "Research Fund", Comparer.OrdinalIgnoreCase) or Text.Contains(p, "RFCS", Comparer.OrdinalIgnoreCase) then "Ricerca carbone/acciaio"
            else "Altri programmi",
        type text
    ),

    AggTipoEnte = Table.AddColumn(AggCategoriaProgramma, "tipo_ente", each
        let
            NoProfit = Text.Lower(if [flag_no_profit] = null then "" else [flag_no_profit]),
            Ong = Text.Lower(if [flag_ong] = null then "" else [flag_ong]),
            Tipo = [tipo_beneficiario]
        in
            if NoProfit = "true" or NoProfit = "yes" then "Non-profit"
            else if Ong = "true" or Ong = "yes" then "ONG"
            else if Text.Contains(Tipo, "university", Comparer.OrdinalIgnoreCase) or Text.Contains(Tipo, "research", Comparer.OrdinalIgnoreCase) or Text.Contains(Tipo, "higher", Comparer.OrdinalIgnoreCase) then "Ricerca/Università"
            else if Text.Contains(Tipo, "SME", Comparer.OrdinalIgnoreCase) or Text.Contains(Tipo, "enterprise", Comparer.OrdinalIgnoreCase) or Text.Contains(Tipo, "company", Comparer.OrdinalIgnoreCase) then "Impresa"
            else if Text.Contains(Tipo, "public", Comparer.OrdinalIgnoreCase) or Text.Contains(Tipo, "government", Comparer.OrdinalIgnoreCase) then "Pubblica amministrazione"
            else "Altro",
        type text
    ),

    AggTipoBeneficiarioIT = Table.AddColumn(AggTipoEnte, "tipo_beneficiario_it", each Record.Field(LabelRec, NormTipo([tipo_beneficiario])), type text),

    AggFasciaImporto = Table.AddColumn(AggTipoBeneficiarioIT, "fascia_importo", each
        let imp = [importo_contrattato] in
            if imp = null then "ND"
            else if imp < 10000 then "micro (<10K)"
            else if imp < 100000 then "piccolo (10K-100K)"
            else if imp < 1000000 then "medio (100K-1M)"
            else if imp < 10000000 then "grande (1M-10M)"
            else "strategico (>10M)",
        type text
    ),

    #"Cleaned Text" = Table.TransformColumns(AggFasciaImporto, {{"beneficiario_nome", Text.Clean, type text}}),
    #"Capitalized Each Word" = Table.TransformColumns(#"Cleaned Text", {{"beneficiario_nome", Text.Proper, type text}}),
    #"Replaced Value" = Table.ReplaceValue(#"Capitalized Each Word", "Srl", "SRL", Replacer.ReplaceText, {"beneficiario_nome"}),
    #"Replaced Value1" = Table.ReplaceValue(#"Replaced Value", "Spa", "SPA", Replacer.ReplaceText, {"beneficiario_nome"}),
    #"Replaced Value2" = Table.ReplaceValue(#"Replaced Value1", "SPAziale", "Spaziale", Replacer.ReplaceText, {"beneficiario_nome"}),
    // === PRIVACY PERSONE FISICHE (decisione 27/11/2026) ============================
    // Nessuno pseudonimo individuale: tutte le righe di classe NATURAL_PERSON confluiscono in un'unica etichetta aggregata
    // e perdono gli attributi che, combinati, potrebbero identificare la persona (citta', NUTS2, partita IVA,
    // oggetto del contributo, luogo dell'azione, date). Restano importi, anno, programma e tipo: gli aggregati economici non cambiano.
    MascheraNP = (t as table, col as text, val as nullable text) as table =>
        Table.RenameColumns(
            Table.RemoveColumns(
                Table.AddColumn(t, col & "_x", each if [tipo_classe] = "NATURAL_PERSON" then val else Record.Field(_, col), type nullable text),
                {col}),
            {{col & "_x", col}}),
    MascheraData = (t as table, col as text) as table =>
        Table.RenameColumns(
            Table.RemoveColumns(
                Table.AddColumn(t, col & "_x", each if [tipo_classe] = "NATURAL_PERSON" then null else Record.Field(_, col), type nullable date),
                {col}),
            {{col & "_x", col}}),
    NPNome = MascheraNP(#"Replaced Value2", "beneficiario_nome", "Persone fisiche (aggregato)"),
    NPCitta = MascheraNP(NPNome, "beneficiario_citta", "Non dichiarata"),
    NPNuts = MascheraNP(NPCitta, "nuts2", "Non attribuito a NUTS2"),
    NPPiva = MascheraNP(NPNuts, "beneficiario_partita_iva", null),
    NPOggetto = MascheraNP(NPPiva, "oggetto_contributo", null),
    NPLuogo = MascheraNP(NPOggetto, "luogo_azione", null),
    NPInizio = MascheraData(NPLuogo, "data_inizio_progetto"),
    Minimizzato = MascheraData(NPInizio, "data_fine_progetto"),
    #"Added Custom" = Table.AddColumn(Minimizzato, "beneficiario_display", each let Base = if Text.Contains([beneficiario_nome], "*") then Text.BeforeDelimiter([beneficiario_nome], "*") else [beneficiario_nome] in Base),
    AggGruppoRRF = Table.AddColumn(#"Added Custom", "gruppo_rrf", each if [categoria_programma] = "Ripresa e resilienza" then "RRF" else "Altri programmi", type text),

    // ROOT CAUSE FIX (see docs/QA_Data_Validation.md): nome_programma contains
    // near-duplicate program names that share the same leading program code
    // but differ in trailing punctuation (e.g. "CODE (incl. Technical
    // Assistance)" vs "CODE (incl - Technical Assistance)"). Grouping
    // Dim_Programma by nome_programma — even case-normalized — still produced
    // one dimension row per punctuation variant, which showed up as duplicate
    // bars ("European Recovery...", "Neighbourhood...") in the Top Programmi
    // visuals. Fix: derive the stable program code (the token before the
    // first space in nome_programma) here on the fact table, and group
    // Dim_Programma on this key instead (powerquery/Dimensions.m).
    AddProgrammaCode = Table.AddColumn(AggGruppoRRF, "programma_code", each
        Text.BeforeDelimiter([nome_programma], " "),
        type text
    )
in
    AddProgrammaCode
