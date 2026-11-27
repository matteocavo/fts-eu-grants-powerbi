// ---- Tipo_Map ----
// Specchio di scripts/tipo_beneficiario_map.csv (approvato il 27/11/2026): unica fonte di verita' per classe e etichetta italiana.
// Una categoria nuova NON entra da sola: va aggiunta a mano come PROPOSED e portata ad APPROVED dopo verifica semantica.
// Il refresh fallisce (ControlloTipi in Fact_Grants) se nei dati c'e' un'etichetta con status diverso da APPROVED (anche RETIRED).
let
    Righe = {
        {"private companies", "OPERATIONAL", "Imprese private", "APPROVED"},
        {"other public bodies", "OPERATIONAL", "Enti pubblici", "APPROVED"},
        {"public bodies", "OPERATIONAL", "Enti pubblici", "RETIRED"},
        {"international organisations", "OPERATIONAL", "Organizzazioni internazionali", "APPROVED"},
        {"eu decentralised agencies", "OPERATIONAL", "Agenzie UE decentrate", "APPROVED"},
        {"ec departments and other eu entities", "OPERATIONAL", "Dipartimenti CE e altri enti UE", "RETIRED"},
        {"member states", "MEMBER_STATE_LEVEL", "Stati membri", "APPROVED"},
        {"member states and national agencies", "MEMBER_STATE_LEVEL", "Stati membri e agenzie nazionali", "RETIRED"},
        {"regions-provinces member states", "SUBNATIONAL_PUBLIC", "Regioni e province", "APPROVED"},
        {"private persons", "NATURAL_PERSON", "Persone fisiche", "APPROVED"},
        {"ex staff member and other nup", "NATURAL_PERSON", "Persone fisiche (ex personale e altri)", "RETIRED"}
    },
    T = Table.FromRows(Righe, {"tipo_norm", "class", "label_it", "status"}),
    Tipizzata = Table.TransformColumnTypes(T, {{"tipo_norm", type text}, {"class", type text}, {"label_it", type text}, {"status", type text}})
in
    Tipizzata
