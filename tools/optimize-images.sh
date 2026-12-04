#!/bin/bash
# Produit les versions web d'une image : plusieurs largeurs, en AVIF + JPEG (repli).
# Outil : sips (intégré à macOS), aucune installation nécessaire.
#
# Limite connue : au-delà de 1023 px sur un côté, sips découpe l'AVIF en tuiles
# (« grid ») que Chrome n'affiche pas. Les AVIF sont donc produits uniquement
# tant que largeur ET hauteur restent < 1024 px ; au-delà, seul le JPEG est produit.
#
# Utilisation : tools/optimize-images.sh <image-source> <nom-de-sortie> [largeurs…]
# Exemple     : tools/optimize-images.sh /tmp/mairie-facade.png mairie-facade 480 640 819
# Sortie      : site/assets/img/<nom>-<largeur>.avif et/ou .jpg

set -euo pipefail

if [ $# -lt 2 ]; then
  echo "Usage : $0 <image-source> <nom-de-sortie> [largeurs…]" >&2
  exit 1
fi

SRC="$1"
NAME="$2"
shift 2
WIDTHS=("$@")
[ ${#WIDTHS[@]} -eq 0 ] && WIDTHS=(480 640 819)

AVIF_QUALITY=55      # 0–100 ; le grain du papier est complété en CSS
JPEG_QUALITY=60      # 0–100
AVIF_MAX_SIDE=1023   # au-delà, sips produit un AVIF en tuiles (non affiché par Chrome)
JPEG_MIN_WIDTH=819   # un seul JPEG de repli, à la plus grande taille

SRC_W=$(sips -g pixelWidth "$SRC" | awk '/pixelWidth/ {print $2}')
SRC_H=$(sips -g pixelHeight "$SRC" | awk '/pixelHeight/ {print $2}')

OUT_DIR="$(cd "$(dirname "$0")/.." && pwd)/site/assets/img"
mkdir -p "$OUT_DIR"

size_ko() { echo $(( $(stat -f%z "$1") / 1024 )); }

for W in "${WIDTHS[@]}"; do
  H=$(( (W * SRC_H + SRC_W / 2) / SRC_W ))
  if [ "$W" -le "$AVIF_MAX_SIDE" ] && [ "$H" -le "$AVIF_MAX_SIDE" ]; then
    sips --resampleWidth "$W" -s format avif -s formatOptions "$AVIF_QUALITY" \
      "$SRC" --out "$OUT_DIR/$NAME-$W.avif" >/dev/null
    printf "%-30s %4s×%-4s %5s Ko\n" "$NAME-$W.avif" "$W" "$H" "$(size_ko "$OUT_DIR/$NAME-$W.avif")"
  fi
  if [ "$W" -ge "$JPEG_MIN_WIDTH" ]; then
    sips --resampleWidth "$W" -s format jpeg -s formatOptions "$JPEG_QUALITY" \
      "$SRC" --out "$OUT_DIR/$NAME-$W.jpg" >/dev/null
    printf "%-30s %4s×%-4s %5s Ko\n" "$NAME-$W.jpg" "$W" "$H" "$(size_ko "$OUT_DIR/$NAME-$W.jpg")"
  fi
done
