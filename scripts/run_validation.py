"""
Esegue scripts/validate_kpis.sql sui cinque parquet 2020-2024 (o su file locali)
e stampa tutti i risultati. Codice di uscita:
    0  tutti i controlli KPI/PROBE sono OK
    1  almeno un controllo KPI/PROBE e' DIFF
    2  errore di esecuzione (rete, file, SQL)

Uso (Windows, dalla root del repository):
    py -m pip install duckdb
    py scripts\\run_validation.py
    py scripts\\run_validation.py --files C:\\dati\\fts_2020.parquet C:\\dati\\fts_2021.parquet ...

I controlli con severita' INFO (cifre storiche/alternative) vengono stampati ma
non fanno fallire l'esecuzione. Con --files su un sottoinsieme di anni i
controlli sui totali a cinque anni risulteranno DIFF: e' atteso.
"""
import argparse
import pathlib
import re
import sys

try:
    import duckdb
except ImportError:
    print("duckdb non installato: py -m pip install duckdb", file=sys.stderr)
    sys.exit(2)

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def fmt(v):
    if type(v).__name__ == "Decimal":
        v = float(v)
    if v is None:
        return "NULL"
    if isinstance(v, float):
        return f"{v:,.4f}".rstrip("0").rstrip(".") if v != int(v) else f"{int(v):,}"
    return str(v)


def print_table(title, cols, rows):
    print(f"\n=== {title} ===")
    data = [[fmt(c) for c in r] for r in rows]
    widths = [max(len(str(h)), *(len(r[i]) for r in data)) if data else len(str(h)) for i, h in enumerate(cols)]
    print("  ".join(str(h).ljust(widths[i]) for i, h in enumerate(cols)))
    print("  ".join("-" * w for w in widths))
    for r in data:
        print("  ".join(r[i].ljust(widths[i]) for i in range(len(cols))))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sql", default=str(pathlib.Path(__file__).with_name("validate_kpis.sql")))
    ap.add_argument("--files", nargs="+", help="parquet locali al posto degli URL pubblici")
    a = ap.parse_args()

    sql = pathlib.Path(a.sql).read_text(encoding="utf-8")
    if a.files:
        lst = ", ".join("'" + str(pathlib.Path(f).resolve()).replace("\\", "/").replace("'", "''") + "'" for f in a.files)
        sql, n = re.subn(r"read_parquet\(\s*\[.*?\]", f"read_parquet([{lst}]", sql, flags=re.S)
        if n != 1:
            print("impossibile sostituire la lista dei parquet nello SQL", file=sys.stderr)
            return 2
        sql = sql.replace("INSTALL httpfs;", "").replace("LOAD httpfs;", "")
        print(f"Modalita' locale: {len(a.files)} file. I totali a cinque anni risulteranno DIFF se mancano anni.")

    con = duckdb.connect()
    try:
        for st in con.extract_statements(sql):
            con.execute(st.query)
        checks = con.execute(
            "SELECT ord, sev, kpi, valore, atteso, esito, fonte_atteso FROM checks ORDER BY ord"
        ).fetchall()
        mix = con.execute(
            "SELECT categoria, round(sum(importo)/1e9,4), round(100.0*sum(importo)/(SELECT importo FROM tot),4) "
            "FROM fact GROUP BY categoria ORDER BY sum(importo) DESC"
        ).fetchall()
        years = con.execute(
            "SELECT anno, count(*), round(sum(importo)/1e9,4) FROM fact GROUP BY anno ORDER BY anno"
        ).fetchall()
    except Exception as e:  # rete, file mancanti, SQL
        print(f"ERRORE: {e}", file=sys.stderr)
        return 2

    print_table("CHECKS", ["ord", "sev", "kpi", "valore", "atteso", "esito", "fonte"], checks)
    print_table("MIX PER CATEGORIA (4 decimali)", ["categoria", "mld_eur", "quota_pct"], mix)
    print_table("TOTALI PER ANNO", ["anno", "righe", "mld_eur"], years)

    fail = [c for c in checks if c[5] == "DIFF" and c[1] in ("KPI", "PROBE")]
    info = [c for c in checks if c[5] == "DIFF" and c[1] == "INFO"]
    print(f"\nRiepilogo: {len(checks)} controlli, {len(fail)} DIFF bloccanti, {len(info)} DIFF informativi.")
    for c in fail:
        print(f"  DIFF  [{c[1]}] {c[2]}: valore={fmt(c[3])} atteso={fmt(c[4])}")
    return 1 if fail else 0


if __name__ == "__main__":
    sys.exit(main())
