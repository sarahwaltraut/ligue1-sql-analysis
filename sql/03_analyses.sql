
-- ---------------------------------------------------------------------
-- Analyse 1 : le classement final de chaque saison
-- ---------------------------------------------------------------------
WITH stats AS (
    SELECT
        saison,
        equipe,
        COUNT(*) AS joues,
        COUNT(*) FILTER (WHERE issue = 'V') AS victoires,
        COUNT(*) FILTER (WHERE issue = 'N') AS nuls,
        COUNT(*) FILTER (WHERE issue = 'D') AS defaites,
        SUM(buts_pour) AS buts_pour,
        SUM(buts_contre) AS buts_contre,
        SUM(buts_pour) - SUM(buts_contre) AS difference,
        SUM(points) AS points
    FROM resultats_equipes
    GROUP BY saison, equipe
)
SELECT
    saison,
    RANK() OVER (
        PARTITION BY saison
        ORDER BY points DESC, difference DESC, buts_pour DESC
    ) AS rang,
    equipe,
    joues,
    victoires,
    nuls,
    defaites,
    buts_pour,
    buts_contre,
    difference,
    points
FROM stats
ORDER BY saison, rang;


-- ---------------------------------------------------------------------
-- Analyse 2 : le champion de chaque saison
-- ---------------------------------------------------------------------
WITH stats AS (
    SELECT
        saison,
        equipe,
        SUM(points) AS points,
        SUM(buts_pour) - SUM(buts_contre) AS difference,
        SUM(buts_pour) AS buts_pour
    FROM resultats_equipes
    GROUP BY saison, equipe
),
classement AS (
    SELECT
        saison,
        equipe,
        points,
        RANK() OVER (
            PARTITION BY saison
            ORDER BY points DESC, difference DESC, buts_pour DESC
        ) AS rang
    FROM stats
)
SELECT saison, equipe AS champion, points
FROM classement
WHERE rang = 1
ORDER BY saison;
-- Conclusion : ...
-- Paris ressort gagnant à la saison 2022-2023 avec 85 points, 76 points en 2023-2024 et 84 points en 2024-2025 


-- ---------------------------------------------------------------------
-- Analyse 3 : l'avantage du terrain existe-t-il ?
-- ---------------------------------------------------------------------
SELECT
    saison,
    COUNT(*) AS nb_matchs,
    ROUND(100.0 * COUNT(*) FILTER (WHERE resultat = 'H') / COUNT(*), 1) AS pct_victoires_dom,
    ROUND(100.0 * COUNT(*) FILTER (WHERE resultat = 'D') / COUNT(*), 1) AS pct_nuls,
    ROUND(100.0 * COUNT(*) FILTER (WHERE resultat = 'A') / COUNT(*), 1) AS pct_victoires_ext
FROM matchs
GROUP BY saison
ORDER BY saison;
-- Conclusion : ...
-- Le pourcentage de victoires à domicile est toujours plus élevés que ceux des matchs nuls et de victoires
-- à l'extérieur donc on pourrait effectivement penser que l'avantage du terrain existe. ---

-- ---------------------------------------------------------------------
-- Analyse 4 : la meilleure attaque et la meilleure défense de chaque saison
-- ---------------------------------------------------------------------
WITH buts AS (
    SELECT
        saison,
        equipe,
        SUM(buts_pour) AS buts_pour,
        SUM(buts_contre) AS buts_contre
    FROM resultats_equipes
    GROUP BY saison, equipe
),
rangs AS (
    SELECT
        saison,
        equipe,
        buts_pour,
        buts_contre,
        RANK() OVER (PARTITION BY saison ORDER BY buts_pour DESC) AS rang_attaque,
        RANK() OVER (PARTITION BY saison ORDER BY buts_contre ASC) AS rang_defense
    FROM buts
)
SELECT
    saison,
    CASE
        WHEN rang_attaque = 1 AND rang_defense = 1 THEN 'meilleure attaque et meilleure défense'
        WHEN rang_attaque = 1 THEN 'meilleure attaque'
        ELSE 'meilleure défense'
    END AS titre,
    equipe,
    buts_pour,
    buts_contre
FROM rangs
WHERE rang_attaque = 1 OR rang_defense = 1
ORDER BY saison, titre;
-- Conclusion : ...
-- Les champions ( Paris SG ) ont la meilleure attaque pour les deux premières saisons mais
-- pas la meilleure défense. Par contre pour la saison 2024-2025, ils ont la meilleure attaque
-- et la meilleure défense.

-- ---------------------------------------------------------------------
-- Analyse 5 : qui dépend le plus de son stade ? (saison 2024-2025)
-- ---------------------------------------------------------------------
SELECT
    equipe,
    SUM(CASE WHEN lieu = 'domicile' THEN points ELSE 0 END) AS points_domicile,
    SUM(CASE WHEN lieu = 'exterieur' THEN points ELSE 0 END) AS points_exterieur,
    SUM(CASE WHEN lieu = 'domicile' THEN points ELSE 0 END)
        - SUM(CASE WHEN lieu = 'exterieur' THEN points ELSE 0 END) AS ecart
FROM resultats_equipes
WHERE saison = '2024-2025'
GROUP BY equipe
ORDER BY ecart DESC;
-- Conclusion : ...
-- Monaco est l'équipe qui dépend le plus de son stade avec une difference de 17 points entre ses
-- matchs à domicile et ses matchs extérieurs, tant dis que Le Havre fait 12 points de plus à l'extérieur


-- ---------------------------------------------------------------------
-- Analyse 6 : la course au titre, journée après journée (2024-2025)
-- Points cumulés du Paris SG.
-- ---------------------------------------------------------------------
SELECT
    ROW_NUMBER() OVER (ORDER BY date_match) AS journee,
    date_match,
    lieu,
    adversaire,
    buts_pour || '-' || buts_contre AS score,
    issue,
    points,
    SUM(points) OVER (ORDER BY date_match) AS points_cumules
FROM resultats_equipes
WHERE saison = '2024-2025'
  AND equipe = 'Paris SG'
ORDER BY date_match;


-- ---------------------------------------------------------------------
-- Analyse 7 : la plus longue série de victoires de chaque saison
-- Technique « gaps and islands » : dans une série de victoires
-- consécutives, l'écart entre le numéro de match et le numéro de
-- victoire reste constant. Cet écart identifie donc chaque série.
-- ---------------------------------------------------------------------
WITH numerotes AS (
    SELECT
        saison,
        equipe,
        date_match,
        issue,
        ROW_NUMBER() OVER (PARTITION BY saison, equipe ORDER BY date_match) AS num_match,
        ROW_NUMBER() OVER (PARTITION BY saison, equipe, issue ORDER BY date_match) AS num_dans_issue
    FROM resultats_equipes
),
series AS (
    SELECT
        saison,
        equipe,
        num_match - num_dans_issue AS groupe,
        COUNT(*) AS longueur,
        MIN(date_match) AS debut,
        MAX(date_match) AS fin
    FROM numerotes
    WHERE issue = 'V'
    GROUP BY saison, equipe, num_match - num_dans_issue
),
classees AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY saison ORDER BY longueur DESC) AS rang
    FROM series
)
SELECT saison, equipe, longueur AS victoires_consecutives, debut, fin
FROM classees
WHERE rang = 1
ORDER BY saison, equipe;
-- Conclusion : ...
-- La plus longue série de victoires a été réalisée en 2022-2023 par Lens ( 7 victoires)
-- puis les deux autres saisons par le PSG ( 8 et 10 victoires)

-- ---------------------------------------------------------------------
-- Analyse 8 : la forme offensive d'une équipe (moyenne mobile sur 5 matchs)
-- ---------------------------------------------------------------------
SELECT
    date_match,
    adversaire,
    buts_pour,
    ROUND(AVG(buts_pour) OVER (
        ORDER BY date_match
        ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
    ), 2) AS moyenne_mobile_5_matchs
FROM resultats_equipes
WHERE saison = '2024-2025'
  AND equipe = 'Paris SG'
ORDER BY date_match;



-- ---------------------------------------------------------------------
-- Analyse 9 : les buts au fil des mois
-- ---------------------------------------------------------------------
SELECT
    DATE_TRUNC('month', date_match)::DATE AS mois,
    COUNT(*) AS nb_matchs,
    SUM(buts_dom + buts_ext) AS buts,
    ROUND(AVG(buts_dom + buts_ext), 2) AS buts_par_match
FROM matchs
GROUP BY DATE_TRUNC('month', date_match)::DATE
ORDER BY mois;


-- ---------------------------------------------------------------------
-- Analyse 10 : l'efficacité devant le but (2024-2025)
-- Buts marqués pour 100 tirs cadrés
-- ---------------------------------------------------------------------
SELECT
    equipe,
    SUM(buts_pour) AS buts,
    SUM(tirs_cadres) AS tirs_cadres,
    ROUND(100.0 * SUM(buts_pour) / NULLIF(SUM(tirs_cadres), 0), 1) AS buts_pour_100_tirs_cadres
FROM resultats_equipes
WHERE saison = '2024-2025'
GROUP BY equipe
ORDER BY buts_pour_100_tirs_cadres DESC;


-- ---------------------------------------------------------------------
-- Analyse 11 : les 10 matchs les plus spectaculaires
-- ---------------------------------------------------------------------
SELECT
    saison,
    date_match,
    equipe_dom,
    buts_dom || '-' || buts_ext AS score,
    equipe_ext,
    buts_dom + buts_ext AS total_buts
FROM matchs
ORDER BY total_buts DESC, date_match
LIMIT 10;


-- ---------------------------------------------------------------------
-- Analyse 12 : les remontadas (menés à la mi-temps, vainqueurs à la fin)
-- ---------------------------------------------------------------------
WITH remontadas AS (
    SELECT saison, equipe_dom AS equipe
    FROM matchs
    WHERE resultat_mi_temps = 'A' AND resultat = 'H'

    UNION ALL

    SELECT saison, equipe_ext AS equipe
    FROM matchs
    WHERE resultat_mi_temps = 'H' AND resultat = 'A'
)
SELECT equipe, COUNT(*) AS nb_remontadas
FROM remontadas
GROUP BY equipe
ORDER BY nb_remontadas DESC, equipe
LIMIT 10;


-- ---------------------------------------------------------------------
-- Analyse 13 : les équipes les plus indisciplinées
-- Barème : 1 point par carton jaune, 3 points par carton rouge
-- ---------------------------------------------------------------------
WITH discipline AS (
    SELECT
        saison,
        equipe,
        SUM(jaunes) AS jaunes,
        SUM(rouges) AS rouges,
        SUM(jaunes) + 3 * SUM(rouges) AS points_discipline
    FROM resultats_equipes
    GROUP BY saison, equipe
),
classees AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY saison ORDER BY points_discipline DESC) AS rang
    FROM discipline
)
SELECT saison, rang, equipe, jaunes, rouges, points_discipline
FROM classees
WHERE rang <= 3
ORDER BY saison, rang;


-- ---------------------------------------------------------------------
-- Analyse 14 : le favori des bookmakers gagne-t-il vraiment ?
-- Favori = l'équipe dont la cote de victoire est la plus basse
-- ---------------------------------------------------------------------
WITH favoris AS (
    SELECT
        saison,
        resultat,
        CASE WHEN cote_dom <= cote_ext THEN 'H' ELSE 'A' END AS favori
    FROM matchs
    WHERE cote_dom IS NOT NULL AND cote_ext IS NOT NULL
)
SELECT
    saison,
    COUNT(*) AS nb_matchs,
    ROUND(100.0 * COUNT(*) FILTER (WHERE resultat = favori) / COUNT(*), 1) AS pct_victoire_favori,
    ROUND(100.0 * COUNT(*) FILTER (WHERE resultat = 'D') / COUNT(*), 1) AS pct_nuls,
    ROUND(100.0 * COUNT(*) FILTER (WHERE resultat <> favori AND resultat <> 'D') / COUNT(*), 1) AS pct_victoire_outsider
FROM favoris
GROUP BY saison
ORDER BY saison;

-- Les 10 plus grosses surprises : les victoires obtenues avec la cote la plus élevée
WITH victoires AS (
    SELECT
        saison,
        date_match,
        equipe_dom,
        buts_dom || '-' || buts_ext AS score,
        equipe_ext,
        CASE resultat WHEN 'H' THEN equipe_dom ELSE equipe_ext END AS vainqueur,
        CASE resultat WHEN 'H' THEN cote_dom ELSE cote_ext END AS cote_vainqueur
    FROM matchs
    WHERE resultat <> 'D'
)
SELECT *
FROM victoires
WHERE cote_vainqueur IS NOT NULL
ORDER BY cote_vainqueur DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Analyse 15 : les cotes sont-elles bien calibrées ?
-- La probabilité implicite d'une cote vaut 1 / cote. On regroupe les
-- victoires à domicile par tranche de probabilité implicite, et on
-- compare avec la fréquence réellement observée.
-- ---------------------------------------------------------------------
WITH probas AS (
    SELECT
        1.0 / cote_dom AS proba_implicite,
        CASE WHEN resultat = 'H' THEN 1 ELSE 0 END AS victoire_dom
    FROM matchs
    WHERE cote_dom IS NOT NULL
),
tranches AS (
    SELECT
        CASE
            WHEN proba_implicite < 0.30 THEN '1. moins de 30 %'
            WHEN proba_implicite < 0.45 THEN '2. de 30 à 45 %'
            WHEN proba_implicite < 0.60 THEN '3. de 45 à 60 %'
            ELSE '4. 60 % et plus'
        END AS tranche,
        proba_implicite,
        victoire_dom
    FROM probas
)
SELECT
    tranche,
    COUNT(*) AS nb_matchs,
    ROUND(100.0 * AVG(proba_implicite), 1) AS proba_implicite_moyenne,
    ROUND(100.0 * AVG(victoire_dom), 1) AS pct_victoires_observees
FROM tranches
GROUP BY tranche
ORDER BY tranche;
-- La somme des probabilités implicites d'un match (1/cote_dom + 1/cote_nul
-- + 1/cote_ext) dépasse 100 % : l'excédent est la marge du bookmaker.
-- Les probabilités implicites sont donc légèrement surestimées.