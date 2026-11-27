# Power Query

- **[Fact_Grants.m](Fact_Grants.m)** — loads the five annual parquet files from public GCS, appends, types, cleans keys and derives `categoria_programma`, `tipo_ente`, `fascia_importo`, `beneficiario_display`, `gruppo_rrf` and `programma_code` (the token before the first space in `nome_programma`, used as the stable programme-grain key — see below). It also aggregates natural persons into a single entry (`Persone fisiche (aggregato)`, no city, NUTS2, VAT number, grant object, place of action or dates).
- **[Tipo_Map.m](Tipo_Map.m)** — in-model mirror of `scripts/tipo_beneficiario_map.csv` (label → class, status APPROVED/RETIRED). `Fact_Grants` fails the refresh (fail-closed) if a `tipo_beneficiario` label is not APPROVED. Keep the two in sync (`scripts/check_tipo_labels.py` checks the labels against the source files).
- **[Dimensions.m](Dimensions.m)** — `Dim_Programma`, `Dim_TipoBeneficiario`, `Dim_Geografia`, `Dim_Beneficiario` (Reference queries off `Fact_Grants`) and `Dim_Anno` (standalone).

Load order: `Tipo_Map` and `Fact_Grants` first, then the five dimension queries.

`Dim_Programma` is grouped at **programme-code grain**, not raw-name grain: raw `nome_programma` values contain near-duplicate punctuation variants that share the same leading code, so grouping directly on `nome_programma` produced duplicate rows/bars for the same programme. `programma_code` (added to `Fact_Grants`) is the join key; `nome_programma_canonical` and `Program Display Clean` are derived, deterministic descriptive columns on `Dim_Programma`. See `docs/QA_Data_Validation.md` ("Dim_Programma — Near-Duplicate Program Names") for the full root-cause writeup.

Relationships (single-direction, dimension → fact):

- `Dim_Anno[anno]` → `Fact_Grants[anno]`
- `Dim_Programma[programma_code]` → `Fact_Grants[programma_code]`
- `Dim_TipoBeneficiario[tipo_beneficiario]` → `Fact_Grants[tipo_beneficiario]`
- `Dim_Geografia[beneficiario_citta]` → `Fact_Grants[beneficiario_citta]`
- `Dim_Beneficiario[beneficiario_nome]` → `Fact_Grants[beneficiario_nome]`

Set `storage.googleapis.com` as a public data source in Power BI Desktop (File → Options → Data Source Settings), otherwise combining the five parquet calls can trigger Formula.Firewall.
