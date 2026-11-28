------------ Contrôle qualité ----------------

-- Contrôle 1 : nombre de matchs par saison
-- Attendu : 380 en 2022-2023 (20 clubs), puis 306 (18 clubs)
SELECT saison, COUNT(*) AS nb_matchs
FROM matchs
GROUP BY saison
ORDER BY saison;

-- Contrôle 2 : nombre d'équipes par saison
-- Attendu : 20, 18, 18
SELECT saison, COUNT(DISTINCT equipe_dom) AS nb_equipes
FROM matchs
GROUP BY saison
ORDER BY saison;

-- Contrôle 3 : dates non converties
-- Attendu : 0
SELECT COUNT(*) AS dates_manquantes
FROM matchs
WHERE date_match IS NULL;

-- Contrôle 4 : doublons (même saison, même affiche)
-- Attendu : aucune ligne
SELECT saison, equipe_dom, equipe_ext, COUNT(*) AS nb
FROM matchs
GROUP BY saison, equipe_dom, equipe_ext
HAVING COUNT(*) > 1;

-- Contrôle 5 : cohérence entre le score et le résultat
-- Attendu : 0
WITH verification AS (
    SELECT
        resultat,
        CASE
            WHEN buts_dom > buts_ext THEN 'H'
            WHEN buts_dom < buts_ext THEN 'A'
            ELSE 'D'
        END AS resultat_attendu
    FROM matchs
)
SELECT COUNT(*) AS resultats_incoherents
FROM verification
WHERE resultat <> resultat_attendu;

-- Contrôle 6 : valeurs manquantes (quelques-unes peuvent être normales)
SELECT
    COUNT(*) FILTER (WHERE cote_dom IS NULL) AS cotes_manquantes,
    COUNT(*) FILTER (WHERE tirs_dom IS NULL) AS tirs_manquants,
    COUNT(*) FILTER (WHERE buts_dom_mi_temps IS NULL) AS mi_temps_manquantes
FROM matchs;

-- Contrôle 7 : resultats_equipes doit avoir exactement 2 fois plus de lignes que matchs
-- Attendu : true
SELECT
    (SELECT COUNT(*) FROM resultats_equipes) AS lignes_resultats,
    (SELECT COUNT(*) FROM matchs) AS lignes_matchs,
    (SELECT COUNT(*) FROM resultats_equipes) = 2 * (SELECT COUNT(*) FROM matchs) AS controle_ok;