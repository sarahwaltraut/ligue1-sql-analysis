-- Exécuté automatiquement par PostgreSQL au premier démarrage (volume vide)

CREATE TABLE matchs (
    saison             TEXT     NOT NULL,
    date_match         DATE     NOT NULL,
    equipe_dom         TEXT     NOT NULL,
    equipe_ext         TEXT     NOT NULL,
    buts_dom           INTEGER  NOT NULL CHECK (buts_dom >= 0),
    buts_ext           INTEGER  NOT NULL CHECK (buts_ext >= 0),
    resultat           CHAR(1)  NOT NULL CHECK (resultat IN ('H', 'D', 'A')),
    buts_dom_mi_temps  INTEGER,
    buts_ext_mi_temps  INTEGER,
    resultat_mi_temps  CHAR(1),
    tirs_dom           INTEGER,
    tirs_ext           INTEGER,
    tirs_cadres_dom    INTEGER,
    tirs_cadres_ext    INTEGER,
    jaunes_dom         INTEGER,
    jaunes_ext         INTEGER,
    rouges_dom         INTEGER,
    rouges_ext         INTEGER,
    cote_dom           NUMERIC(6, 2),
    cote_nul           NUMERIC(6, 2),
    cote_ext           NUMERIC(6, 2),
    PRIMARY KEY (saison, equipe_dom, equipe_ext)
);

-- Une ligne par équipe et par match : chaque match apparaît deux fois
CREATE VIEW resultats_equipes AS
SELECT
    saison,
    date_match,
    equipe_dom AS equipe,
    equipe_ext AS adversaire,
    'domicile' AS lieu,
    buts_dom AS buts_pour,
    buts_ext AS buts_contre,
    tirs_cadres_dom AS tirs_cadres,
    jaunes_dom AS jaunes,
    rouges_dom AS rouges,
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
    tirs_cadres_ext,
    jaunes_ext,
    rouges_ext,
    CASE resultat WHEN 'A' THEN 'V' WHEN 'D' THEN 'N' ELSE 'D' END,
    CASE resultat WHEN 'A' THEN 3 WHEN 'D' THEN 1 ELSE 0 END
FROM matchs;