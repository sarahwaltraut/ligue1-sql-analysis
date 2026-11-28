# Analyse SQL de la Ligue 1 (2022-2025)

Analyse de trois saisons complètes de Ligue 1 (2022-2023 à 2024-2025, 992 matchs) avec **SQL** et **DuckDB** : classements, avantage du terrain, dynamique des équipes dans le temps, efficacité offensive, discipline et fiabilité des cotes des bookmakers.

Le projet suit la démarche d'un data engineer : téléchargement automatisé des données brutes, transformation en tables propres, contrôles qualité, puis analyses.

## Résultats clés

> ⟨À compléter avec TES résultats : 4 à 6 phrases courtes, chacune avec un chiffre.⟩

- **Avantage du terrain :** ⟨XX⟩ % des matchs sont gagnés par l'équipe qui reçoit, contre ⟨XX⟩ % par l'équipe qui se déplace (analyse 3).
- **Domination parisienne :** ⟨équipe⟩ termine champion des trois saisons, avec ⟨XX⟩, ⟨XX⟩ et ⟨XX⟩ points (analyse 2).
- **Les bookmakers :** le favori l'emporte dans ⟨XX⟩ % des matchs ; la plus grosse surprise est la victoire de ⟨équipe⟩ à une cote de ⟨X.XX⟩ (analyse 14).
- **Efficacité :** en 2024-2025, ⟨équipe⟩ est l'équipe la plus efficace, avec ⟨XX⟩ buts pour 100 tirs cadrés (analyse 10).
- ⟨Ton constat le plus surprenant.⟩

## Questions étudiées

| # | Question | Techniques SQL |
| --- | --- | --- |
| 1 | Quel est le classement final de chaque saison ? | CTE, `FILTER`, `RANK() OVER` |
| 2 | Qui est champion chaque saison ? | fonction de fenêtre + filtre sur le rang |
| 3 | L'avantage du terrain existe-t-il ? | agrégats conditionnels |
| 4 | Quelles sont la meilleure attaque et la meilleure défense ? | deux classements `RANK()` |
| 5 | Quelles équipes dépendent le plus de leur stade ? | tableau croisé avec `CASE WHEN` |
| 6 | Comment évoluent les points du champion, match après match ? | total cumulé `SUM() OVER (ORDER BY)` |
| 7 | Quelle est la plus longue série de victoires ? | technique « gaps and islands » |
| 8 | Comment évolue la forme offensive d'une équipe ? | moyenne mobile `ROWS BETWEEN` |
| 9 | À quelle période de la saison marque-t-on le plus ? | `DATE_TRUNC` |
| 10 | Quelles équipes sont les plus efficaces devant le but ? | ratio protégé par `NULLIF` |
| 11 | Quels sont les matchs les plus spectaculaires ? | tri + `LIMIT` |
| 12 | Quelles équipes réussissent le plus de remontadas ? | `UNION ALL` |
| 13 | Quelles équipes sont les plus indisciplinées ? | barème + `RANK()` |
| 14 | Le favori des bookmakers gagne-t-il vraiment ? | `CASE WHEN`, agrégats conditionnels |
| 15 | Les cotes sont-elles bien calibrées ? | probabilités implicites par tranche |

## Architecture

```
football-data.co.uk
        │  scripts/telecharger_donnees.sh   (curl, contrôle des fichiers vides)
        ▼
data/raw/F1_2223.csv, F1_2324.csv, F1_2425.csv      ← données brutes
        │  sql/01_import.sql                 (read_csv, nettoyage, typage)
        ▼
table matchs              ← un match par ligne, colonnes renommées et typées
        │  UNION ALL
        ▼
table resultats_equipes   ← une ligne par équipe et par match
        │  sql/02_controles.sql   →   contrôles qualité
        ▼
sql/03_analyses.sql       ← 15 analyses
```

La table `resultats_equipes` présente chaque match deux fois, du point de vue de chaque équipe. Ce format « long » simplifie toutes les analyses par équipe (classements, séries, forme).

## Contrôles qualité

Avant toute analyse, `sql/02_controles.sql` vérifie :

| Contrôle | Attendu | Obtenu |
| --- | --- | --- |
| Matchs par saison | 380 / 306 / 306 | ⟨à compléter⟩ |
| Équipes par saison | 20 / 18 / 18 | ⟨à compléter⟩ |
| Dates non converties | 0 | ⟨à compléter⟩ |
| Matchs en double | 0 | ⟨à compléter⟩ |
| Résultat incohérent avec le score | 0 | ⟨à compléter⟩ |
| Cotes ou statistiques manquantes | à documenter | ⟨à compléter⟩ |
| `resultats_equipes` = 2 × `matchs` | vrai | ⟨à compléter⟩ |

## Lancer le projet

Prérequis : Linux (ou WSL), `curl` et la [CLI DuckDB](https://duckdb.org/).

```bash
git clone https://github.com/sarahwaltraut/ligue1-sql-analysis.git
cd ligue1-sql-analysis

./scripts/telecharger_donnees.sh              # 1. télécharger les données
duckdb ligue1.duckdb < sql/01_import.sql      # 2. créer les tables propres
duckdb ligue1.duckdb < sql/02_controles.sql   # 3. contrôler la qualité
duckdb ligue1.duckdb < sql/03_analyses.sql    # 4. lancer les analyses
```

Les données et la base DuckDB ne sont pas versionnées : elles se régénèrent avec les commandes ci-dessus.

## Limites

- Le « numéro de journée » de l'analyse 6 correspond à l'ordre chronologique des matchs de l'équipe ; il peut différer de la journée officielle en cas de match reporté.
- Le départage du classement utilise les points, puis la différence de buts, puis les buts marqués ; le règlement officiel de la Ligue 1 comporte d'autres critères (confrontations directes, etc.).
- Les cotes sont celles d'un seul bookmaker (Bet365) et incluent sa marge : les probabilités implicites sont légèrement surestimées.
- Trois saisons seulement : les tendances observées restent à confirmer sur une période plus longue.

## Pistes d'amélioration

- Automatiser le téléchargement et l'import avec un orchestrateur (Airflow).
- Charger les données dans PostgreSQL et transformer les tables avec dbt.
- Ajouter un tableau de bord pour visualiser les résultats.

## Source des données

Données gratuites de [football-data.co.uk](https://football-data.co.uk/), utilisées à des fins d'apprentissage.