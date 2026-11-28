#!/usr/bin/env bash
# Télécharge les résultats de Ligue 1 depuis football-data.co.uk
# Usage : ./scripts/telecharger_donnees.sh

set -euo pipefail

DOSSIER="data/raw"
mkdir -p "$DOSSIER"

for SAISON in 2223 2324 2425; do
    URL="https://football-data.co.uk/mmz4281/${SAISON}/F1.csv"
    echo "Téléchargement de la saison ${SAISON}..."
    curl -sSf -o "${DOSSIER}/F1_${SAISON}.csv" "$URL"
done

echo "Terminé :"
wc -l "${DOSSIER}"/F1_*.csv