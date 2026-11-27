"""
Check source data — FTS EU Grants
==================================
Verifica indipendente della fonte dati (parquet pubblici DataCivicLab) usata
dal modello Power BI, per rispondere alla domanda: "il dataset è davvero
limitato ai beneficiari italiani, o è globale?"

Cosa fa:
1. Scarica i 5 parquet annuali (2020-2024) direttamente dal bucket pubblico.
2. Stampa lo schema completo (per vedere se esiste un campo paese/country
   che in Power Query non è stato selezionato).
3. Calcola il tasso di popolamento (non-null) di zona_geografica e nuts2.
4. Aggrega importo_contrattato e conteggio grant per zona_geografica,
   per capire quanto pesa realmente la fetta "non Italia/non dichiarata".
5. Fa lo stesso per nuts2, per confermare se è quello il vero campo
   geografico "Italia".

Uso:
    pip install pandas pyarrow requests
    python check_source_data.py

Nota: richiede accesso di rete a storage.googleapis.com, quindi va eseguito
in locale con una connessione a Internet.
"""

import pandas as pd

YEARS = [2020, 2021, 2022, 2023, 2024]
BASE_URL = "https://storage.googleapis.com/dataciviclab-clean/fts_eu_grants/{year}/fts_eu_grants_{year}_clean.parquet"


def load_all_years() -> pd.DataFrame:
    frames = []
    for year in YEARS:
        url = BASE_URL.format(year=year)
        print(f"Scarico {year} da {url} ...")
        df = pd.read_parquet(url)
        df["_source_year"] = year
        frames.append(df)
        print(f"  -> {len(df):,} righe, {len(df.columns)} colonne")
    return pd.concat(frames, ignore_index=True)


def main() -> None:
    df = load_all_years()

    print("\n=== SCHEMA COMPLETO (tutte le colonne nel parquet grezzo) ===")
    for col in sorted(df.columns):
        print(f"  - {col} ({df[col].dtype})")

    country_like = [c for c in df.columns if "paese" in c.lower() or "country" in c.lower()]
    print(f"\n=== Colonne che sembrano indicare un PAESE: {country_like or 'NESSUNA'} ===")

    print("\n=== Tasso di popolamento (non-null / non-blank) ===")
    for col in ["zona_geografica", "nuts2", "beneficiario_citta"]:
        if col in df.columns:
            non_blank = df[col].notna() & (df[col].astype(str).str.strip() != "") & (df[col].astype(str) != "-")
            pct = non_blank.mean() * 100
            print(f"  {col}: {pct:.2f}% popolato ({non_blank.sum():,} / {len(df):,} righe)")

    print("\n=== Distribuzione importo_contrattato per zona_geografica (top 20) ===")
    if "zona_geografica" in df.columns:
        zg = df.copy()
        zg["zona_geografica"] = zg["zona_geografica"].fillna("").replace("", "(blank)").replace("-", "(blank)")
        agg = (
            zg.groupby("zona_geografica")
            .agg(importo_totale=("importo_contrattato", "sum"), n_grant=("importo_contrattato", "size"))
            .sort_values("importo_totale", ascending=False)
        )
        agg["quota_%"] = (agg["importo_totale"] / agg["importo_totale"].sum() * 100).round(4)
        pd.set_option("display.float_format", lambda x: f"{x:,.2f}")
        print(agg.head(20))

    print("\n=== Distribuzione importo_contrattato per nuts2 (top 20) ===")
    if "nuts2" in df.columns:
        n2 = df.copy()
        n2["nuts2"] = n2["nuts2"].fillna("").replace("", "(blank)").replace("-", "(blank)")
        agg2 = (
            n2.groupby("nuts2")
            .agg(importo_totale=("importo_contrattato", "sum"), n_grant=("importo_contrattato", "size"))
            .sort_values("importo_totale", ascending=False)
        )
        agg2["quota_%"] = (agg2["importo_totale"] / agg2["importo_totale"].sum() * 100).round(4)
        print(agg2.head(20))

    print("\n=== Conclusione ===")
    print(
        "Se 'zona_geografica' risulta popolato solo su una piccola minoranza di righe "
        "e concentra importi minimi rispetto al totale, significa che il dataset non è "
        "filtrato per l'Italia: FTS registra tutti i beneficiari diretti UE nel mondo, "
        "e zona_geografica viene valorizzato principalmente per i beneficiari extra-UE "
        "(aiuti umanitari/cooperazione). 'nuts2' è probabilmente il campo corretto da "
        "usare per una narrativa centrata sull'Italia."
    )


if __name__ == "__main__":
    main()
