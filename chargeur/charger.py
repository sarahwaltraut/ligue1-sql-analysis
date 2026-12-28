"""Charge les CSV bruts de football-data.co.uk (Ligue 1) dans PostgreSQL."""
import csv
import os
import re
import sys
from datetime import datetime
from pathlib import Path

import psycopg

# Colonne du CSV -> colonne de la table, et fonction de conversion
COLONNES = {
    "HomeTeam": ("equipe_dom", str),
    "AwayTeam": ("equipe_ext", str),
    "FTHG": ("buts_dom", int),
    "FTAG": ("buts_ext", int),
    "FTR": ("resultat", str),
    "HTHG": ("buts_dom_mi_temps", int),
    "HTAG": ("buts_ext_mi_temps", int),
    "HTR": ("resultat_mi_temps", str),
    "HS": ("tirs_dom", int),
    "AS": ("tirs_ext", int),
    "HST": ("tirs_cadres_dom", int),
    "AST": ("tirs_cadres_ext", int),
    "HY": ("jaunes_dom", int),
    "AY": ("jaunes_ext", int),
    "HR": ("rouges_dom", int),
    "AR": ("rouges_ext", int),
    "B365H": ("cote_dom", float),
    "B365D": ("cote_nul", float),
    "B365A": ("cote_ext", float),
}

COLONNES_TABLE = ["saison", "date_match"] + [nom for nom, _ in COLONNES.values()]


def saison_depuis_nom(chemin):
    """F1_2324.csv -> '2023-2024'."""
    trouve = re.search(r"F1_(\d{2})(\d{2})", chemin.name)
    if trouve is None:
        raise ValueError(f"Nom de fichier inattendu : {chemin.name}")
    debut, fin = trouve.groups()
    return f"20{debut}-20{fin}"


def convertir_date(texte):
    """Accepte 12/08/2022 et 12/08/22."""
    for format_date in ("%d/%m/%Y", "%d/%m/%y"):
        try:
            return datetime.strptime(texte, format_date).date()
        except ValueError:
            continue
    raise ValueError(f"Date illisible : {texte!r}")


def convertir(valeur, type_cible):
    """Cellule vide -> None (NULL en SQL), sinon conversion dans le bon type."""
    valeur = (valeur or "").strip()
    if valeur == "":
        return None
    return type_cible(valeur)


def lire_fichier(chemin):
    saison = saison_depuis_nom(chemin)
    lignes = []
    with open(chemin, encoding="utf-8-sig", newline="") as f:
        for brut in csv.DictReader(f):
            if not (brut.get("HomeTeam") or "").strip():
                continue  # ligne vide en fin de fichier
            ligne = [saison, convertir_date(brut["Date"])]
            for colonne_csv, (_, type_cible) in COLONNES.items():
                ligne.append(convertir(brut.get(colonne_csv), type_cible))
            lignes.append(ligne)
    return lignes


def main():
    dossier = Path(os.environ.get("DOSSIER_DONNEES", "/donnees"))
    fichiers = sorted(dossier.glob("F1_*.csv"))
    if not fichiers:
        print(f"Aucun fichier F1_*.csv dans {dossier}")
        sys.exit(1)

    toutes_les_lignes = []
    for chemin in fichiers:
        lignes = lire_fichier(chemin)
        print(f"{chemin.name} : {len(lignes)} matchs lus")
        toutes_les_lignes.extend(lignes)

    insertion = (
        f"INSERT INTO matchs ({', '.join(COLONNES_TABLE)}) "
        f"VALUES ({', '.join(['%s'] * len(COLONNES_TABLE))})"
    )

    with psycopg.connect(
        host=os.environ["PGHOST"],
        port=os.environ.get("PGPORT", "5432"),
        user=os.environ["PGUSER"],
        password=os.environ["PGPASSWORD"],
        dbname=os.environ["PGDATABASE"],
    ) as conn:
        with conn.cursor() as cur:
            cur.execute("TRUNCATE matchs")
            cur.executemany(insertion, toutes_les_lignes)
            cur.execute("SELECT saison, COUNT(*) FROM matchs GROUP BY saison ORDER BY saison")
            for saison, nb in cur.fetchall():
                print(f"Saison {saison} : {nb} matchs en base")


if __name__ == "__main__":
    main()