# DAX Measures

Create a dedicated `_Measures` table (no columns, disconnected from the model) and paste all measures there — keeps the model tree clean and separates logic from data tables.

- **[Core_Measures.dax](Core_Measures.dax)** — base aggregations (totals, averages, YoY, moving average) and data-quality ratios (masked beneficiaries, undeclared city). Used across every page.
- **[Advanced_KPIs.dax](Advanced_KPIs.dax)** — concentration and diversity analytics: Top N share, Herfindahl-Hirschman Index on beneficiary funding, programme diversity index, beneficiary ranking. These depend on measures defined in `Core_Measures.dax`.

`Programma Principale per Beneficiario` was copied verbatim from the live model via Tabular Editor (read-only) on 2026-08-27 and is now exported in `Advanced_KPIs.dax`. Its live Format String was empty (unset) at copy time — the auto-import script's naming heuristic doesn't have a case for this measure name and would apply the currency default (`€ #,##0`) on first creation, which is wrong for a text-returning measure. If re-running `scripts/Import_DAX_Measures.csx` ever creates this measure fresh, set its Format String back to General/Text manually afterward.

## Deploying the measures

Two ways to load these into the model:

- **Recommended — automated:** run [`scripts/Import_DAX_Measures.csx`](../scripts/Import_DAX_Measures.csx) from Tabular Editor 2 (External Tools in Power BI Desktop → Tabular Editor → C# Script tab → F5 → Ctrl+S). It creates `_Measures`, hides the dummy column, and imports both files with display folders (`Core` / `Advanced KPIs`) applied automatically. Re-running it after editing a `.dax` file updates existing measures in place — no duplicates.
- **Manual fallback:** create `_Measures` yourself, hide the dummy column, then paste each measure block individually via Home → New Measure. Load order matters here: `Core_Measures.dax` first, then `Advanced_KPIs.dax` (which depends on it).

**Where the script finds the `.dax` files.** No absolute path is stored in the script. It resolves the folder in this order: (1) the `basePathOverride` variable at the top of the script (edit locally, do not commit); (2) the `FTS_DAX_DIR` environment variable, e.g. `setx FTS_DAX_DIR "C:\path\to\repo\dax"` in PowerShell, then restart Power BI Desktop so Tabular Editor inherits it; (3) a folder picker shown at run time. If the folder or either file is missing, the script stops before touching the model.

**Test status (2026-11-27, Tabular Editor 2.28.0, command-line mode, throwaway empty `.bim` in a temp folder, no `.pbix` opened).** Passed: 33 measures created (22 `Core`, 11 `Advanced KPIs`) with the expected descriptions and format strings; a second run on the output model leaves 33 measures, no duplicates; a non-existent folder and a folder missing one `.dax` file both stop the script with the documented error and produce no output model. **Not tested:** the folder-picker dialog (needs an interactive session), the `FTS_DAX_DIR` variable inherited when Tabular Editor is launched from Power BI Desktop's External Tools, hiding the dummy column (a calculated table only gets its column on deployment), and any deployment to the live model.

### Testing the import script without touching the real model

Run the script against a throwaway model that is never connected to the report, so the real semantic model cannot be changed:

1. Close nothing and do not open the `.pbix`. Start **Tabular Editor 2 on its own** (not from External Tools) and choose File → New → Model. Leave it empty; DAX expressions are not validated at assignment time, so measures referencing `Fact_Grants` can still be created.
2. Set the folder: either paste the path into `basePathOverride` in the script window (do not save this edit into the repository), or set `FTS_DAX_DIR` in a PowerShell window and start TE2 from that same window, or leave both empty to test the folder picker.
3. Run the script (F5). Expected: a table `_Measures` with **33 measures** (22 in display folder `Core`, 11 in `Advanced KPIs`), each with description `Auto-imported from <file>`; `% ...` measures with format `0.0%`, HHI/diversity with `0.0000`, counts with `#,##0`, the others `€ #,##0`.
4. Run it a second time: still 33 measures (updates in place, no duplicates).
5. Negative tests, each in a fresh empty model: (a) `basePathOverride = @"C:\does\not\exist"` must raise "DAX folder not found" and leave **no** `_Measures` table; (b) point it to a folder containing only one of the two `.dax` files: must raise "File not found" and leave no `_Measures` table.
6. Close TE2 and choose **No** when asked to save. Nothing is written anywhere.

Optional, once the above passes: repeat on a *copy* of the `.pbix` saved under another name, never on the original.

### Source of truth split

The script deliberately separates what it owns from what it doesn't:

- **Always synced from the `.dax` files:** `Expression`, `DisplayFolder`, `Description`. These are the measure's logic — they belong in version control, and every script run brings the model back in line with the files.
- **Only set once, on first creation:** `FormatString`. If you tweak a measure's format manually in Power BI later (e.g. switch a currency measure to show millions), re-running the script leaves it alone. Flip `overwriteFormat = true` at the top of the script if you ever want to force-reset all formats back to the naming-convention defaults.

Day-to-day workflow: edit a `.dax` file in VS Code → save → Tabular Editor → Run script (F5) → Ctrl+S → back to Power BI. No manual measure editing inside Power BI Desktop; the `.dax` files are the only place formulas get written.
