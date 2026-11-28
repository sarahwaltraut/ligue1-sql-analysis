# Analyse SQL de la Ligue 1 (2022-2025)

Analyse de trois saisons complètes de Ligue 1 (2022-2023 à 2024-2025, 992 matchs) avec **SQL** et **DuckDB** : classements, avantage du terrain, dynamique des équipes dans le temps, efficacité offensive, discipline et fiabilité des cotes des bookmakers.

Le projet suit la démarche d'un data engineer : téléchargement automatisé des données brutes, transformation en tables propres, contrôles qualité, puis analyses.

## Résultats clés


- **Avantage du terrain :**  46.7 % des matchs sont gagnés par l'équipe qui reçoit, contre 33.0 % par l'équipe qui se déplace pour la saison 2024-2025 par exemple (analyse 3).
- **Domination parisienne :** Paris SG termine champion des trois saisons, avec 85, 76 et 84 points (analyse 2).
- **Les bookmakers :** le favori l'emporte dans 54.7, 51.0 et 53.9 % des matchs pour chaque saison respective; la plus grosse surprise est la victoire de Lorient face au PSG à une cote de 12 (analyse 14).
- **Les plus beaux spectacles :** Le match le plus mouvementé fut celui de Lyon contre Montpellier dans la saison de 2022-2023, avec un score de 5-4 pour un total de 9 buts (analyse 11).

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