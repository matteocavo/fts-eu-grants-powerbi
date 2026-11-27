"""
Controllo FAIL-CLOSED sulle etichette `tipo_beneficiario` dei parquet DataCivicLab.

Da eseguire PRIMA di ogni refresh del modello Power BI. Il controllo fallisce se:
  - nei dati compare un'etichetta non presente in scripts/tipo_beneficiario_map.csv;
  - un'etichetta presente nei dati non ha stato APPROVED nella mappa; RETIRED (etichette storiche) e' sempre bloccante (ogni nuova categoria richiede una
    revisione esplicita: cambiare lo stato a mano e documentarlo nel commit).
Con --allow-proposed lo stato PROPOSED e' tollerato (solo prova a secco, non per il refresh).

Uso (Windows, dalla root del repository):
    py scripts\check_tipo_labels.py
    py scripts\check_tipo_labels.py --files C:\dati\fts_2020.parquet ...   (file locali)
Codici di uscita: 0 ok, 1 categoria sconosciuta o non approvata, 2 errore di esecuzione.
"""
import argparse, csv, pathlib, re, sys
try:
    import duckdb
except ImportError:
    print("duckdb non installato: py -m pip install duckdb", file=sys.stderr); sys.exit(2)
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")

URLS = [f"https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/{y}/fts_eu_grants_{y}_clean.parquet" for y in range(2020, 2025)]
norm = lambda s: re.sub(r" +", " ", (s or "").strip()).lower()

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", default=str(pathlib.Path(__file__).with_name("tipo_beneficiario_map.csv")))
    ap.add_argument("--files", nargs="+")
    ap.add_argument("--allow-proposed", action="store_true")
    a = ap.parse_args()
    try:
        rows = list(csv.DictReader(open(a.map, encoding="utf-8")))
        m = {}
        for r in rows:
            k = norm(r["tipo_norm"])
            if k in m: raise ValueError(f"etichetta duplicata nella mappa: {k}")
            if r["class"] not in ("OPERATIONAL", "MEMBER_STATE_LEVEL", "SUBNATIONAL_PUBLIC", "NATURAL_PERSON"): raise ValueError(f"classe non valida: {r['class']}")
            if r["status"] not in ("APPROVED", "PROPOSED", "RETIRED"): raise ValueError(f"stato non valido: {r['status']}")
            m[k] = r
        files = a.files or URLS
        con = duckdb.connect()
        if not a.files:
            con.execute("INSTALL httpfs; LOAD httpfs;")
        lst = ", ".join("'" + str(pathlib.Path(f).resolve()).replace("\\", "/") + "'" if a.files else "'" + f + "'" for f in files)
        found = con.execute(f"select coalesce(nullif(tipo_beneficiario,''),'(vuoto)') t, count(*), round(sum(importo_contrattato)/1e6,2) from read_parquet([{lst}], union_by_name=true) group by 1 order by 3 desc").fetchall()
    except Exception as e:
        print(f"ERRORE: {e}", file=sys.stderr); return 2
    bad = False
    print(f"{'etichetta (dati)':40s}{'righe':>8s}{'mln EUR':>12s}  {'classe':20s}{'stato':10s}esito")
    for t, n, s in found:
        r = m.get(norm(t))
        if r is None:
            esito, cls, st, bad = "SCONOSCIUTA", "-", "-", True
        elif r["status"] == "RETIRED" or (r["status"] != "APPROVED" and not a.allow_proposed):
            esito, cls, st, bad = ("RITIRATA" if r["status"]=="RETIRED" else "NON APPROVATA"), r["class"], r["status"], True
        else:
            esito, cls, st = ("OK" if r["status"] == "APPROVED" else "OK (PROPOSED, a secco)"), r["class"], r["status"]
        print(f"{t:40s}{n:>8,}{s:>12,.2f}  {cls:20s}{st:10s}{esito}")
    seen = {norm(t) for t, _, _ in found}
    for k, r in m.items():
        if k not in seen: print(f"  nota: '{k}' e' in mappa ma non nei dati ({r['in_files_2026_11_26']} nel ricalcolo del 26/11)")
    print("\nRISULTATO:", "BLOCCATO - revisione esplicita richiesta prima del refresh/HHI operativo" if bad else "OK")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main())
