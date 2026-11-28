-- Crée la table propre « matchs » à partir des CSV bruts de football-data.co.uk
CREATE OR REPLACE TABLE matchs AS
SELECT
    -- La saison se déduit du nom du fichier : F1_2324.csv donne 2023-2024
    '20' || substr(regexp_extract(filename, 'F1_(\d{4})', 1), 1, 2)
        || '-20' || substr(regexp_extract(filename, 'F1_(\d{4})', 1), 3, 2) AS saison,
    try_strptime("Date", ['%d/%m/%Y', '%d/%m/%y'])::DATE AS date_match,
    HomeTeam AS equipe_dom,
    AwayTeam AS equipe_ext,
    FTHG AS buts_dom,
    FTAG AS buts_ext,
    FTR AS resultat,
    HTHG AS buts_dom_mi_temps,
    HTAG AS buts_ext_mi_temps,
    HTR AS resultat_mi_temps,
    HS AS tirs_dom,
    "AS" AS tirs_ext,
    HST AS tirs_cadres_dom,
    AST AS tirs_cadres_ext,
    HY AS jaunes_dom,
    AY AS jaunes_ext,
    HR AS rouges_dom,
    AR AS rouges_ext,
    B365H AS cote_dom,
    B365D AS cote_nul,
    B365A AS cote_ext
FROM read_csv(
    'data/raw/F1_*.csv',
    union_by_name = true,
    filename = true,
    types = {'Date': 'VARCHAR'}
)
WHERE HomeTeam IS NOT NULL;

-- Une ligne par équipe et par match : chaque match apparaît deux fois
CREATE OR REPLACE TABLE resultats_equipes AS
SELECT
    saison,
    date_match,
    equipe_dom AS equipe,
    equipe_ext AS adversaire,
    'domicile' AS lieu,
    buts_dom AS buts_pour,
    buts_ext AS buts_contre,
    CASE resultat WHEN 'H' THEN 'V' WHEN 'D' THEN 'N' ELSE 'D' END AS issue,
    CASE resultat WHEN 'H' THEN 3 WHEN 'D' THEN 1 ELSE 0 END AS points
FROM matchs

UNION ALL

SELECT
    saison,
    date_match,
    equipe_ext,
    equipe_dom,
    'exterieur',
    buts_ext,
    buts_dom,
    CASE resultat WHEN 'A' THEN 'V' WHEN 'D' THEN 'N' ELSE 'D' END,
    CASE resultat WHEN 'A' THEN 3 WHEN 'D' THEN 1 ELSE 0 END
FROM matchs;