# FTS EU Grants — Analisi Power BI dei finanziamenti diretti UE a beneficiari italiani

**[English](README.md) | Italiano**

![Sintesi Esecutiva della dashboard FTS EU Grants](assets/screenshots/executive-summary.png)

Analisi interattiva in Power BI dei grant a gestione diretta dell'Unione Europea assegnati a beneficiari italiani (2020–2024). Trasforma i dati a livello di singolo record del Financial Transparency System (FTS) della Commissione europea in una dashboard executive di sette pagine, sostenuta da un modello dati documentato, misure DAX, trasformazioni Power Query, validazione SQL indipendente e un trattamento esplicito dei dati personali.

**Dashboard live:** [apri il report](https://app.powerbi.com/view?r=eyJrIjoiNjNjMDVkOWQtNTllNS00MmUzLWI4OGEtN2IwNTdjYjNiYWNkIiwidCI6IjgwNjZmMmRlLTgxZDctNGVjNC04Y2E5LTgzNzVjOTA4NjViNSJ9) (Power BI, Publish to web; titoli delle pagine in italiano) · [export PDF](reports/DataCivicLab_FTS_EU_Grants.pdf)

> **Perimetro.** Il progetto copre i finanziamenti UE a *gestione diretta* registrati in FTS per beneficiari in Italia. Non rappresenta l'intero budget UE ricevuto dall'Italia ed esclude i fondi strutturali a gestione concorrente (shared management).

## Numeri chiave

Verificati e pubblicati il 27 novembre 2026, sui file ripubblicati da DataCivicLab il 26 novembre 2026.

| KPI | Valore |
|---|---|
| Importo contrattato | **€108,6 miliardi** |
| Grant | **40.423** |
| Beneficiari distinti (modello pubblicabile) | **6.083** |
| HHI operativo (esclusi gli Stati membri) | **0,0359** |
| Quota Top 10 beneficiari (operativa) | **42,1%** |
| Quota Recovery and Resilience Facility (RRF) sull'importo | **84,3%** |
| Variazione annua | **−16,5%** |
| Programmi | 140 |
| Pagine del report | 7 |

**Come leggere il conteggio dei beneficiari.** 6.083 è il numero di beneficiari distinti *dopo l'aggregazione privacy*: le 361 righe di persone fisiche confluiscono in un'unica voce, quindi il valore non è confrontabile 1:1 con il conteggio grezzo della fonte (6.109). La pagina Esplora Grant esclude le persone fisiche e mostra 40.062 grant e 6.082 beneficiari. La carta dei beneficiari nella pagina Analisi Beneficiari mostra "6K" per il formato numerico.

**KPI attuali e fotografia del 29 ottobre.** Una versione precedente della dashboard, costruita sui file disponibili il 29 ottobre 2026, mostrava 40.444 grant, 6.120 beneficiari e un HHI operativo di 0,0361. Questi valori sono **storici**: restano solo in [`docs/Data_Snapshot.md`](docs/Data_Snapshot.md) e nelle sezioni esplicitamente storiche di [`docs/QA_Data_Validation.md`](docs/QA_Data_Validation.md) e [`docs/Methodology.md`](docs/Methodology.md). Le differenze derivano dai file a monte (−21 righe, persone fisiche) e da un cambio di etichetta in `tipo_beneficiario` che ha richiesto di rimappare la classe Stati membri; sono spiegate e riconciliate nella pagina della fotografia.

## Cosa dimostra questo progetto

- **Analisi guidata da domande di business**: quanti fondi diretti UE arrivano a beneficiari italiani, quali programmi li concentrano, chi li riceve, quanto è concentrata la distribuzione, dove sono dichiarati i beneficiari e come è cambiato il profilo in cinque anni.
- **Progettazione dei KPI con conoscenza del dominio**: un indice Herfindahl–Hirschman (HHI) grezzo di circa 0,73 si è rivelato matematicamente corretto ma fuorviante (vedi il caso di validazione), quindi il modello mantiene un HHI grezzo e un HHI *operativo*.
- **Qualità e validazione dei dati**: ricalcolo indipendente dei KPI in SQL (DuckDB), script di controllo della sorgente e un log QA documentato.
- **Controlli fail-closed**: un'etichetta `tipo_beneficiario` nuova o ritirata blocca il refresh Power Query, le misure DAX operative e lo script di controllo preventivo, invece di alterare un KPI in silenzio.
- **Privacy by design**: le persone fisiche vengono aggregate e private degli attributi identificativi prima di arrivare al report.
- **Modellazione dimensionale e DAX**: star schema, relazioni unidirezionali, misure documentate (`dax/`) in una tabella `_Measures` dedicata.
- **Dashboard design e storytelling**: layout executive, linguaggio visivo coerente, avvertenze esplicite nella pagina in cui servono.
- **Documentazione riproducibile**: metodologia, data dictionary, note di architettura, limiti e log di verifica.

## Domande a cui risponde

- Quanti fondi diretti UE arrivano a beneficiari italiani?
- Quali programmi concentrano la maggior parte delle risorse?
- Chi riceve i fondi e quanto è concentrata la distribuzione?
- Dove sono localizzati i beneficiari dichiarati?
- Come è cambiato il profilo dei finanziamenti tra 2020 e 2024?

## Caso di validazione: un HHI corretto ma poco utile

Durante la validazione dei KPI l'HHI risultava insolitamente alto (circa `0,73`). Invece di modificare la formula, sono stati verificati la logica DAX, l'ETL e i dati sorgente. 507 record relativi a **REPUBBLICA ITALIANA\* REPUBLIQUE ITALIENNE ITALIAN REPUBLIC** valgono €92,57 miliardi, e sei grant del Recovery and Resilience Facility da soli rappresentano €91,58 miliardi. FTS li registra a livello di Stato membro (etichetta `Member States` nei file del 26 novembre 2026, `Member States and national agencies` in quelli precedenti), principalmente sotto `ECFIN - Directorate-General for Economic and Financial Affairs`.

Conclusione: l'HHI grezzo è corretto e fedele al modo in cui FTS registra i fondi RRF, ma non risponde alla domanda executive "quanto è concentrato il funding tra i beneficiari operativi?". Il modello mantiene quindi due misure: `Funding Concentration HHI` (grezzo, fedele alla fonte) e `Funding Concentration HHI Excl Member States` (KPI operativo usato nella Sintesi Esecutiva; regioni e province incluse).

## Anteprima

Le sette pagine del report, esportate dal report pubblicato. PDF completo: [`reports/DataCivicLab_FTS_EU_Grants.pdf`](reports/DataCivicLab_FTS_EU_Grants.pdf).

| Pagina (tab Power BI → titolo visibile) | Cosa mostra |
|---|---|
| Executive Summary → *Sintesi Esecutiva* | KPI principali, andamento annuale, mix di finanziamento, top beneficiari e programmi |
| Funding Landscape → *Panorama dei Finanziamenti* | distribuzione per programma e categoria, con l'effetto RRF |
| Beneficiary Intelligence → *Analisi Beneficiari* | concentrazione operativa (HHI, quota top 10) e principali beneficiari |
| Geographic Distribution → *Distribuzione Geografica* | sede dichiarata del beneficiario per regione NUTS2, con le avvertenze |
| Funding Evolution → *Evoluzione dei Finanziamenti* | trend 2020–2024, RRF e altri programmi |
| Grant Explorer → *Esplora Grant* | tabella di dettaglio con filtri (persone fisiche escluse) |
| Methodology → *Metodologia* | perimetro, fonte, avvertenze su NUTS2 e RRF |

![Sintesi Esecutiva](assets/screenshots/executive-summary.png)
![Panorama dei Finanziamenti](assets/screenshots/funding-landscape.png)
![Analisi Beneficiari](assets/screenshots/beneficiary-intelligence.png)
![Distribuzione Geografica](assets/screenshots/geographic-distribution.png)
![Evoluzione dei Finanziamenti](assets/screenshots/funding-evolution.png)
![Esplora Grant](assets/screenshots/grant-explorer.png)
![Metodologia](assets/screenshots/methodology.png)

## Architettura e modello dati

![Architettura](assets/architecture/architecture.svg)

```text
FTS (Commissione europea, XLSX annuali)
        ↓  pipeline DataCivicLab (DuckDB SQL: raw → clean → mart, filtro paese_beneficiario = Italy)
Parquet pubblici su Google Cloud Storage
        ↓
Power Query M  →  Fact_Grants + dimensioni
        ↓
Misure DAX (_Measures)
        ↓
Dashboard executive Power BI
```

```text
Dim_Programma          ──┐
Dim_TipoBeneficiario   ──┤
Dim_Geografia          ──┼── 1:* ── Fact_Grants ── *:1 ── Dim_Anno
Dim_Beneficiario       ──┘
```

`Tipo_Map` è una piccola tabella di supporto (etichetta → classe, stato) usata dal controllo fail-closed. Dettagli (in inglese): [`docs/Architecture.md`](docs/Architecture.md), [`docs/Data_Dictionary.md`](docs/Data_Dictionary.md).

## Privacy e dati personali

I file pubblicati il 26 novembre 2026 includono beneficiari di tipo `Private Persons` (361 righe nel 2020–2024). Ai sensi dell'art. 38(7) del Regolamento finanziario UE i dati personali vanno rimossi due anni dopo la fine dell'esercizio di impegno, e la fonte li sta già ritirando. Nel modello:

- le persone fisiche confluiscono in un'unica voce (`Persone fisiche (aggregato)`) e perdono città, NUTS2, partita IVA, oggetto del contributo, luogo dell'azione e date; restano importi, anno, programma e tipo, quindi conteggi e aggregati economici non cambiano;
- la pagina Esplora Grant le esclude (filtro di pagina sulla classe `NATURAL_PERSON`), gli slicer sul tipo non le offrono e l'export dati dal report è disattivato;
- nessun record individuale di persona fisica compare in alcuna visualizzazione.

Rischio residuo: le differenze tra aggregati con e senza persone fisiche possono ancora rivelare l'ordine di grandezza del loro totale (circa €13,8 milioni su €108,6 miliardi).

## Riprodurre l'analisi

Il file `.pbix` **non** è versionato; il modello si ricostruisce dal codice di questo repository.

1. In Power BI Desktop aggiungi `storage.googleapis.com` come origine dati pubblica, poi crea le query in quest'ordine: `powerquery/Tipo_Map.m`, `powerquery/Fact_Grants.m`, `powerquery/Dimensions.m` (relazioni in [`powerquery/README.md`](powerquery/README.md), in inglese).
2. Distribuisci le misure con `scripts/Import_DAX_Measures.csx` da Tabular Editor 2, oppure incolla a mano `dax/Core_Measures.dax` e poi `dax/Advanced_KPIs.dax` (vedi [`dax/README.md`](dax/README.md)).
3. Controlli indipendenti opzionali (Python 3 con `duckdb`):

```text
py -m pip install duckdb
py scripts\check_tipo_labels.py     # controllo fail-closed sulle etichette tipo_beneficiario (prima di ogni refresh)
py scripts\run_validation.py        # ricalcola i KPI in SQL dai parquet pubblici
```

Il 27 novembre 2026 la validazione ha eseguito 31 controlli sui file ripubblicati, con 0 differenze. I commenti degli script e alcuni loro messaggi sono in italiano.

Pattern dei parquet pubblici (anni 2020–2024):

```text
https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/{year}/fts_eu_grants_{year}_clean.parquet
```

Grana: 1 riga = 1 record grant/beneficiario nel file annuale FTS.

## Struttura del repository

```text
.
├── README.md / README.it.md        punti di ingresso bilingue (inglese / italiano)
├── LICENSE                         MIT (codice e documentazione originali)
├── assets/
│   ├── screenshots/                7 PNG, una per pagina del report
│   └── architecture/               diagramma di architettura
├── docs/                           documentazione tecnica (inglese)
│   ├── Architecture.md
│   ├── Data_Dictionary.md
│   ├── Data_Snapshot.md            fotografia storica del 29/10/2026 e riconciliazione
│   ├── Methodology.md
│   └── QA_Data_Validation.md
├── dax/                            Core_Measures.dax, Advanced_KPIs.dax
├── powerquery/                     Fact_Grants.m, Dimensions.m, Tipo_Map.m
├── powerbi/                        powerbi_theme.json (tema del report: Visualizza → Temi → Sfoglia temi)
├── scripts/                        Import_DAX_Measures.csx, check_source_data.py,
│                                   check_tipo_labels.py, run_validation.py,
│                                   validate_kpis.sql, tipo_beneficiario_map.csv
└── reports/                        export PDF del report
```

`.pbix`, dati parquet, backup e note di lavoro locali sono esclusi dal versionamento ([.gitignore](.gitignore)).

## Stack tecnico

Power BI Desktop · Power Query M · DAX · modellazione star schema · Tabular Editor 2 (deploy delle misure) · SQL (DuckDB) e Python 3 per la validazione · parquet pubblici su Google Cloud Storage.

## DataCivicLab

Questo repository è un **progetto personale** di Matteo Cavo. **Non** è un repository ufficiale di DataCivicLab e DataCivicLab non lo avalla. L'autore è membro del core team di DataCivicLab.

[DataCivicLab](https://dataciviclab.org/) è una community civic-tech italiana che rende i dati pubblici più leggibili e riutilizzabili.

- Organizzazione GitHub: [github.com/dataciviclab](https://github.com/dataciviclab)
- Sito: [dataciviclab.org](https://dataciviclab.org/)
- Pipeline FTS EU Grants: [`dataset-incubator/candidates/fts-eu-grants`](https://github.com/dataciviclab/dataset-incubator/tree/main/candidates/fts-eu-grants)

| | Chi | Cosa |
|---|---|---|
| **Questo repository** | Matteo Cavo | Dashboard Power BI, modello analitico, misure DAX, trasformazioni Power Query, validazione (controlli SQL, controlli fail-closed), trattamento privacy e documentazione |
| **A monte** | DataCivicLab | Pipeline di acquisizione e preparazione e parquet puliti, costruiti a partire dai dati FTS della Commissione europea |

In questo repository non è distribuito alcun logo o asset di marca DataCivicLab; il credito è solo testuale. Vedi "Marchi" più sotto.

## Fonti dati

- **Fonte primaria**: [Financial Transparency System (FTS)](https://ec.europa.eu/budget/financial-transparency-system/), Commissione europea, file annuali 2020–2024. I dati non sono inclusi in questo repository.
- **Pipeline di preparazione e parquet puliti**: DataCivicLab, [`dataset-incubator/candidates/fts-eu-grants`](https://github.com/dataciviclab/dataset-incubator/tree/main/candidates/fts-eu-grants) (organizzazione: [github.com/dataciviclab](https://github.com/dataciviclab), sito: [dataciviclab.org](https://dataciviclab.org/)).

## Limiti

- FTS copre i finanziamenti UE a gestione diretta e indiretta; i fondi a gestione concorrente (fino al 75% della spesa del bilancio UE, secondo il sito FTS), come i fondi strutturali, sono fuori perimetro e coperti da altre fonti come OpenCoesione.
- `anno` è l'anno del file FTS, non la data di inizio, fine o pagamento di un progetto.
- `nuts2` è la sede dichiarata del beneficiario, non la destinazione territoriale dei fondi. "Italia" è un aggregato nazionale, non una regione, ed è escluso dal confronto tra regioni.
- Una quota rilevante dell'importo è priva di attribuzione NUTS2 (€25,29 miliardi, di cui il 96,2% a livello di Stato membro, in gran parte RRF).
- Categoria di programma, tipo di ente del beneficiario e fascia d'importo sono classificazioni derivate per la navigazione, non tassonomie ufficiali della Commissione.
- Il conteggio di 6.083 beneficiari dipende dall'aggregazione privacy (vedi sopra).
- HHI operativo e quota Top 10 escludono per scelta i beneficiari a livello di Stato membro; l'HHI grezzo è documentato nella metodologia.

## Licenze e attribuzioni

| Componente | Titolare | Licenza / condizioni |
|---|---|---|
| Codice e documentazione originali (DAX, Power Query, script, `docs/`, file README, `powerbi_theme.json`, diagramma di architettura) | Matteo Cavo | MIT, vedi [LICENSE](LICENSE) |
| Dati FTS | Commissione europea | Non inclusi. FTS non indica una licenza propria; si applica la [nota legale della Commissione](https://commission.europa.eu/legal-notice_en) (contenuti UE sotto CC BY 4.0 salvo diversa indicazione, con attribuzione e indicazione delle modifiche; loghi e nomi esclusi; diritti di terzi e di persone fisiche identificabili da verificare; ultima lettura 27/11/2026) |
| Pipeline e parquet clean (`dataset-incubator`, GCS) | DataCivicLab | `dataset-incubator` è sotto licenza MIT (Copyright 2026 DataCivicLab). Non duplicati qui; i parquet non hanno una licenza propria, valgono le condizioni della fonte |
| Nome e logo DataCivicLab | DataCivicLab | Non inclusi come file. Nessuna autorizzazione o linea guida sul marchio trovata; credito solo testuale |
| Report Power BI pubblicato (link e PDF) | Matteo Cavo | Pubblicato con "Publish to web"; screenshot e PDF sono illustrativi, i dati restano sotto le condizioni della fonte |

La licenza MIT copre solo il codice e la documentazione originali. **Non** è estesa ai dataset, ai marchi o ai contenuti di terzi elencati sopra.

### Marchi

Il marchio DataCivicLab non è distribuito come file, ma resta visibile nell'output del report: nel footer e nell'intestazione dei sette screenshot, nel footer del PDF e nel report pubblicato e nel `.pbix` (non versionato). Sono presentati come output del progetto, non come risorsa di marca riutilizzabile; se DataCivicLab indicasse un uso diverso, verranno sostituiti con versioni senza marchio.

## Autore

**Matteo Cavo** — Data & BI Analyst · [GitHub](https://github.com/matteocavo) · [LinkedIn](https://www.linkedin.com/in/matteo-cavo/) · [Portfolio](https://matteocavo.github.io/)
