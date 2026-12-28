# Analyse SQL de la Ligue 1 (2022-2025)

Analyse de trois saisons complètes de Ligue 1 (de 2022-2023 à 2024-2025, soit 992 matchs) : classements, avantage du terrain, dynamique des équipes dans le temps, efficacité offensive, discipline et fiabilité des cotes des bookmakers.

Le projet suit la démarche d'un data engineer : téléchargement automatisé des données brutes, transformation en tables propres, contrôles qualité, puis analyses. Il existe en deux versions, qui exécutent les mêmes requêtes :

- une version **DuckDB**, légère, pour explorer les données en local ;
- une version **PostgreSQL avec Docker**, sous forme de pipeline conteneurisé lancé en une seule commande.

**Technologies :** SQL, DuckDB, PostgreSQL 16, Python, Docker, Docker Compose, Bash

## Résultats clés

- **Avantage du terrain :** en 2024-2025, l'équipe qui reçoit remporte 46,7 % des matchs, contre 33,0 % pour l'équipe qui se déplace (analyse 3).
- **Domination parisienne :** le Paris SG est champion des trois saisons, avec 85, 76 et 84 points (analyse 2).
- **Les bookmakers :** le favori l'emporte dans 54,7 %, 51,0 % et 53,9 % des matchs selon la saison. La plus grosse surprise est la victoire de Lorient face au Paris SG, alors que la cote de Lorient était de 12 (analyse 14).
- **Le plus beau spectacle :** le match le plus prolifique est Lyon-Montpellier en 2022-2023, avec un score de 5-4, soit 9 buts (analyse 11).

## Questions étudiées

| # | Question | Techniques SQL |
| --- | --- | --- |
| 1 | Quel est le classement final de chaque saison ? | CTE, `FILTER`, `RANK() OVER` |
| 2 | Qui est champion chaque saison ? | fonction de fenêtre et filtre sur le rang |
| 3 | L'avantage du terrain existe-t-il ? | agrégats conditionnels |
| 4 | Quelles sont la meilleure attaque et la meilleure défense ? | deux classements `RANK()` |
| 5 | Quelles équipes dépendent le plus de leur stade ? | tableau croisé avec `CASE WHEN` |
| 6 | Comment évoluent les points du champion, match après match ? | total cumulé `SUM() OVER (ORDER BY)` |
| 7 | Quelle est la plus longue série de victoires ? | technique « gaps and islands » |
| 8 | Comment évolue la forme offensive d'une équipe ? | moyenne mobile `ROWS BETWEEN` |
| 9 | À quelle période de la saison marque-t-on le plus ? | `DATE_TRUNC` |
| 10 | Quelles équipes sont les plus efficaces devant le but ? | ratio protégé par `NULLIF` |
| 11 | Quels sont les matchs les plus spectaculaires ? | tri et `LIMIT` |
| 12 | Quelles équipes réussissent le plus de remontadas ? | `UNION ALL` |
| 13 | Quelles équipes sont les plus indisciplinées ? | barème et `RANK()` |
| 14 | Le favori des bookmakers gagne-t-il vraiment ? | `CASE WHEN`, agrégats conditionnels |
| 15 | Les cotes sont-elles bien calibrées ? | probabilités implicites par tranche |

Avant les analyses, 7 contrôles qualité vérifient les données : nombre de matchs et d'équipes par saison, dates non converties, doublons, cohérence entre le score et le résultat, valeurs manquantes.

## Structure du dépôt

```
ligue1-sql-analysis/
├── scripts/telecharger_donnees.sh   télécharge les 3 saisons depuis football-data.co.uk
├── sql/
│   ├── 01_import.sql                import et nettoyage (version DuckDB)
│   ├── 02_controles.sql             contrôles qualité (DuckDB et PostgreSQL)
│   └── 03_analyses.sql              les 15 analyses (DuckDB et PostgreSQL)
├── postgres/init/01_schema.sql      schéma PostgreSQL : table, contraintes, vue
├── chargeur/                        chargeur Python conteneurisé
├── docker-compose.yml               pipeline db → chargeur → analyses
├── .env.example                     variables à copier dans .env
└── resultats/                       rapports produits par les deux versions
```

## Version DuckDB

Prérequis : Linux (ou WSL), `curl` et la [CLI DuckDB](https://duckdb.org/).

```bash
git clone https://github.com/sarahwaltraut/ligue1-sql-analysis.git
cd ligue1-sql-analysis

bash scripts/telecharger_donnees.sh             # 1. télécharger les données
duckdb ligue1.duckdb < sql/01_import.sql        # 2. créer les tables propres
duckdb ligue1.duckdb < sql/02_controles.sql     # 3. contrôler la qualité
duckdb ligue1.duckdb < sql/03_analyses.sql      # 4. lancer les analyses
```

Les données et la base DuckDB ne sont pas versionnées : elles se régénèrent avec les commandes ci-dessus.

## Version PostgreSQL avec Docker

Le même projet tourne aussi comme un **pipeline conteneurisé** : une seule commande crée la base, charge les données, puis lance les contrôles qualité et les analyses.

```
CSV bruts ──► chargeur (Python) ──► PostgreSQL 16 ──► contrôles et analyses (psql)
                                                         └──► resultats/rapport_postgres.txt
```

### Ce que fait chaque partie

| Dossier ou fichier | Rôle |
| --- | --- |
| `postgres/init/01_schema.sql` | crée la table `matchs` avec ses contraintes (clé primaire, `NOT NULL`, `CHECK`) et la vue `resultats_equipes` ; exécuté automatiquement au premier démarrage de la base |
| `chargeur/` | script Python conteneurisé : lit les 3 CSV, convertit les types et charge les 992 matchs en une seule transaction (il peut être relancé sans créer de doublons) |
| `docker-compose.yml` | enchaîne les 3 services : `db` → `chargeur` → `analyses`. Chaque étape attend que la précédente ait réussi |
| `sql/02_controles.sql`, `sql/03_analyses.sql` | les mêmes requêtes que la version DuckDB, exécutées sans modification |

### Lancer le pipeline

Prérequis : Docker avec Docker Compose.

```bash
git clone https://github.com/sarahwaltraut/ligue1-sql-analysis.git
cd ligue1-sql-analysis

bash scripts/telecharger_donnees.sh   # télécharger les données
cp .env.example .env                  # puis choisir un mot de passe dans .env
mkdir -p resultats                    # dossier où sera écrit le rapport
docker compose up -d                  # lancer tout le pipeline
```

Le rapport est écrit dans `resultats/rapport_postgres.txt`. Pour explorer la base (port défini par `POSTGRES_PORT` dans `.env`, 5433 par défaut) :

```bash
psql postgresql://<utilisateur>:<mot de passe>@localhost:5433/ligue1
```

### Ce que j'ai appris

- **Les contraintes protègent les données dès l'insertion :** un résultat inconnu, un match en double ou une date manquante sont refusés par la base, au lieu d'être découverts plus tard par un contrôle qualité.
- **L'enchaînement des étapes :** la base doit être prête (`service_healthy`) avant le chargement, et le chargement doit avoir réussi (`service_completed_successfully`) avant les analyses. Si une étape échoue, les suivantes ne se lancent pas.
- **Un même SQL ne se comporte pas toujours pareil selon le moteur :** `7 / 2` vaut 3,5 dans DuckDB mais 3 dans PostgreSQL (division entière). Tous les pourcentages sont donc calculés avec `100.0 * ...` pour obtenir le même résultat sur les deux moteurs.

## Limites

- Le « numéro de journée » de l'analyse 6 correspond à l'ordre chronologique des matchs de l'équipe ; il peut différer de la journée officielle en cas de match reporté.
- Le départage du classement utilise les points, puis la différence de buts, puis les buts marqués ; le règlement officiel de la Ligue 1 comporte d'autres critères (confrontations directes, etc.).
- Les cotes sont celles d'un seul bookmaker (Bet365) et incluent sa marge : les probabilités implicites sont légèrement surestimées.
- Trois saisons seulement : les tendances observées restent à confirmer sur une période plus longue.

## Pistes d'amélioration

- Transformer les tables et tester les données avec dbt.
- Orchestrer le téléchargement, le chargement et les analyses avec Airflow, pour mettre les données à jour automatiquement.
- Ajouter un tableau de bord pour visualiser les résultats.

## Source des données

Données gratuites de [football-data.co.uk](https://football-data.co.uk/), utilisées à des fins d'apprentissage.