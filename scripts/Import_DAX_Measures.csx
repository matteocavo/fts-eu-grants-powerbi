// ====================================================================
// Import_DAX_Measures.csx
//
// Synchronizes DAX measures from repository to Power BI model.
//
// Source of truth:
//     dax/Core_Measures.dax
//     dax/Advanced_KPIs.dax
//
// Synchronizes:
//     - Expression
//     - Display Folder
//     - Description
//
// Preserves:
//     - Format String
//     - Display Units
//     - Manual formatting
//
// Set overwriteFormat = true to reset formats.
//
// Usage:
//   1. Edit Core_Measures.dax / Advanced_KPIs.dax in VS Code, save
//   2. Power BI Desktop -> External Tools -> Tabular Editor
//   3. Paste/keep this script in the "C# Script" tab, Run script (F5)
//   4. Ctrl+S in Tabular Editor to push changes back to Power BI Desktop
//
// Where are the .dax files? (no absolute path is stored in this script)
// The folder is resolved in this order, first match wins:
//   a) basePathOverride below  - edit it locally, do not commit your path
//   b) environment variable FTS_DAX_DIR  - e.g. in PowerShell:
//        setx FTS_DAX_DIR "C:\path\to\repo\dax"
//      then restart Power BI Desktop so Tabular Editor inherits it
//   c) a folder picker dialog, shown at run time
// If the folder or one of the two .dax files is missing, the script stops
// BEFORE touching the model.
// ====================================================================

bool overwriteFormat = false;

// Optional local override (leave empty in the repository).
string basePathOverride = "";

// 0. Resolve and validate the DAX folder before changing anything
string basePath = basePathOverride;
if (string.IsNullOrWhiteSpace(basePath))
    basePath = System.Environment.GetEnvironmentVariable("FTS_DAX_DIR");
if (string.IsNullOrWhiteSpace(basePath))
{
    using (var dlg = new System.Windows.Forms.FolderBrowserDialog())
    {
        dlg.Description = "Select the folder that contains Core_Measures.dax and Advanced_KPIs.dax (<repo>\\dax)";
        if (dlg.ShowDialog() == System.Windows.Forms.DialogResult.OK)
            basePath = dlg.SelectedPath;
    }
}
string[] files = { "Core_Measures.dax", "Advanced_KPIs.dax" };
if (string.IsNullOrWhiteSpace(basePath) || !System.IO.Directory.Exists(basePath))
    throw new System.Exception("DAX folder not found. Set basePathOverride, or the FTS_DAX_DIR environment variable, or pick the folder in the dialog.");
foreach (var f in files)
    if (!System.IO.File.Exists(System.IO.Path.Combine(basePath, f)))
        throw new System.Exception("File not found: " + System.IO.Path.Combine(basePath, f));

// 1. Create (or reuse) the _Measures table
var measuresTable = Model.Tables.Contains("_Measures")
    ? Model.Tables["_Measures"]
    : Model.AddCalculatedTable("_Measures", "ROW(\"_Measures\", 0)");

foreach (var col in measuresTable.Columns)
    col.IsHidden = true;

// 2. Import every measure block from the resolved folder (see step 0)
foreach (var fileName in files)
{
    string folder = fileName.StartsWith("Core") ? "Core" : "Advanced KPIs";
    string content = System.IO.File.ReadAllText(System.IO.Path.Combine(basePath, fileName));

    // Split into raw blocks on blank lines - do NOT filter by leading "//"
    // here, a block can legitimately start with an explanatory comment
    // and still contain a real measure below it.
    var rawBlocks = System.Text.RegularExpressions.Regex.Split(content, @"\r?\n\r?\n+")
        .Select(b => b.Trim())
        .Where(b => b.Length > 0);

    foreach (var rawBlock in rawBlocks)
    {
        // Strip comment lines wherever they are in the block (header
        // comments, inline comments right before a measure, etc.)
        var lines = rawBlock.Split(new[] { "\r\n", "\n" }, StringSplitOptions.None)
                             .Where(l => !l.TrimStart().StartsWith("//")).ToList();
        string clean = string.Join("\n", lines).Trim();

        // Nothing left after stripping comments -> this was a pure
        // documentation block (e.g. the file header), skip it.
        if (string.IsNullOrEmpty(clean)) continue;

        int eq = clean.IndexOf('=');
        if (eq < 0) continue;

        string name = clean.Substring(0, eq).Trim();
        string expr = clean.Substring(eq + 1).Trim();
        if (string.IsNullOrEmpty(name)) continue;

        bool isNew = !measuresTable.Measures.Contains(name);
        var m = isNew ? measuresTable.AddMeasure(name) : measuresTable.Measures[name];

        // Logic - always synced from the .dax file (source of truth)
        m.Expression = expr;
        m.DisplayFolder = folder;
        m.Description = "Auto-imported from " + fileName;

        // Presentation - only touched on first creation, or if forced
        if (isNew || overwriteFormat)
        {
            string n = name.ToLower();
            if (n.Contains("%") || n.Contains("share"))
                m.FormatString = "0.0%";
            else if (n.Contains("hhi") || n.Contains("diversity"))
                m.FormatString = "0.0000";
            else if (n.Contains("numero") || n.Contains("count") || n.Contains("rank") || n.Contains("durata"))
                m.FormatString = "#,##0";
            else if (n.Contains("medio") || n.Contains("average") || n.Contains("median"))
                m.FormatString = "€ #,##0";
            else
                m.FormatString = "€ #,##0";
        }
    }
}
