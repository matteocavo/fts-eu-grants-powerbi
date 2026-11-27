# Data snapshot behind the published KPIs

The KPIs published on 2026-10-29 (40,444 grants, 6,120 beneficiaries, €108.6bn, operational HHI 0.0361) describe a **historical snapshot** of the DataCivicLab parquet files. The Power BI model was then updated on 2026-11-27 to the files re-published on 2026-11-26 (40,423 grants, 6,083 beneficiaries after the aggregation of natural persons, operational HHI 0.0359; see `docs/QA_Data_Validation.md`). This page keeps the historical figures. This page records what the snapshot is, how it differs, and how much of that is verified.

## Provenance

| Item | Value |
|---|---|
| Report built from | the five annual parquet files (2020-2024) as served up to 2026-10-29; the `.pbix` was last saved 2026-10-29 12:05 |
| Evidence for the snapshot content | the `Fact_Grants` and dimension tables read **read-only from a backup copy of the `.pbix`** (SHA-256 `54f89623…36c9`); 40,444 rows, 29 columns |
| Files as re-published | all annual files rewritten on 2026-11-26 11:52 UTC by `toolkit` 1.53.0 from a new FTS CSV export (2024: 110 MB input, 6,934 rows) |
| Earlier versions of the files | **not recoverable**: the storage bucket holds a single generation per object; the snapshot can only be inspected through the `.pbix` |

## Differences between the snapshot and the re-published files

| Year | Rows (snapshot) | Rows (re-published) | Difference |
|---|---|---|---|
| 2020 | 8,484 | 8,480 | -4 |
| 2021 | 6,129 | 6,127 | -2 |
| 2022 | 10,329 | 10,323 | -6 |
| 2023 | 8,559 | 8,559 | 0 |
| 2024 | 6,943 | 6,934 | -9 |
| **Total** | **40,444** | **40,423** | **-21** |

What the comparison shows (aggregate comparison by year and category; the files carry no row key in the model, so identity of individual rows was not checked):

- **2020-2023:** every difference is inside the natural-person classes. 12 rows labelled `Ex staff member and other NUP` (4 in 2020, 2 in 2021, 6 in 2022; €210,008.31 in total) no longer appear. All other rows match in number and amount, to the cent.
- **2024:** 9 fewer `Private persons` rows (42 to 33; -€109,450). The remaining 6,901 rows keep their count and have a combined amount €382,319 higher (a source revision), so the 2024 total moves from €23,260,389,843.73 to €23,260,662,712.73.
- **Net effect:** -21 grants, -11 distinct beneficiaries (6,120 to 6,109, all natural persons), total €108,638,580,971 to €108,638,643,832 (+€62,861, +0.00006%).
- **Consistent with** the removal of natural-person data required by Article 38(7) of the Financial Regulation; the source does not state this, so it remains an interpretation.
- **Taxonomy:** in the snapshot, 2020-2023 already used the new `tipo_beneficiario` labels and 2024 the older ones (`Public Bodies`, `Member States and national agencies`, `EC departments and other EU entities`, `Private persons`); the re-published files use the new labels for every year. See `scripts/tipo_beneficiario_map.csv`.

## Published KPIs versus the same definitions on the re-published files

| KPI | Published (snapshot) | Re-published files, same formula | Note |
|---|---|---|---|
| Contracted amount | €108.6bn | €108.6bn | unchanged |
| Grants | 40,444 | 40,423 | -21 |
| Unique beneficiaries | 6,120 | 6,109 | -11 |
| YoY 2024 vs 2023 | -16.5% | -16.5% | unchanged |
| Programmes | 140 | 140 | unchanged |
| RRF share | 84.3% | 84.3% | unchanged |
| Operational HHI | 0.0361 | 0.7268 | the formula tests a label that no longer exists; **not a real change in concentration** |
| Top 10 share | 42.2% | 91.3% | same cause |

The last two lines are the reason the snapshot is documented rather than refreshed silently: refreshing the model without changing the measures would publish a wrong operational HHI and Top 10 share.

## Verification status

| Statement | Status |
|---|---|
| Snapshot KPIs reproduce from the `.pbix` data (HHI 0.0361, 6,120 beneficiaries, Top 10 share 42.2%, top-10 bar chart) | done, by independent recomputation on the data read from the backup copy |
| Re-published files produce the figures above | done, `scripts/run_validation.py` and an independent recomputation, 2026-11-27 |
| Cause of the -21 rows | partly verified: category-level counts and amounts match the explanation; row-level identity not available |
| Cause of the +€382,319 revision in 2024 | not verified (source revision assumed) |
| Whether the snapshot can be rebuilt from public files | **no**: only the `.pbix` holds it |
