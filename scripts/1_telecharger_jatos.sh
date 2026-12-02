#!/usr/bin/env bash
# Télécharge toutes les réponses de l'étude depuis l'API de JATOS (MindProbe)
# et les dépose dans donnees_brutes/ (fichier lu ensuite par scripts/2_analyser_donnees.R).
# Variables : JATOS_TOKEN (obligatoire, jeton personnel « jap_... »),
#             JATOS_URL (défaut : https://jatos.mindprobe.eu), JATOS_STUDY_ID (défaut : 29874).
set -euo pipefail
: "${JATOS_TOKEN:?Définir JATOS_TOKEN (jeton créé dans MindProbe : votre nom > My API tokens)}"
JATOS_URL="${JATOS_URL:-https://jatos.mindprobe.eu}"
JATOS_STUDY_ID="${JATOS_STUDY_ID:-29874}"

cd "$(dirname "$0")/.."
mkdir -p donnees_brutes
rm -f donnees_brutes/jatos_api_*
sortie="donnees_brutes/jatos_api_$(date -u +%Y%m%d%H%M%S)"

code=$(curl -sS -X POST "$JATOS_URL/jatos/api/v1/results/data?studyId=$JATOS_STUDY_ID" \
  -H "Authorization: Bearer $JATOS_TOKEN" \
  -H "accept: application/zip, text/plain" \
  -o "$sortie.tmp" -w "%{http_code}")
if [ "$code" != "200" ]; then
  echo "Échec du téléchargement (code HTTP $code). Vérifier le jeton et le numéro d'étude." >&2
  head -c 500 "$sortie.tmp" >&2 || true
  rm -f "$sortie.tmp"; exit 1
fi
# ZIP (commence par « PK ») ou texte brut
if [ "$(head -c 2 "$sortie.tmp")" = "PK" ]; then mv "$sortie.tmp" "$sortie.zip"; f="$sortie.zip"
else mv "$sortie.tmp" "$sortie.txt"; f="$sortie.txt"; fi
echo "Réponses téléchargées : $f ($(wc -c < "$f" | tr -d ' ') octets)"
