#!/usr/bin/env bash
# capture.sh : capture d'écran nommée automatiquement pour les TP.
#
#   capture.sh tp 14                 -> fixe le TP courant (TP14)
#   capture.sh "handshake TLS"       -> captures/TP14/TP14_etape3_handshake-tls.png
#   capture.sh -w "config nginx"     -> fenêtre active seulement
#   capture.sh -s "trame ESP"        -> zone à sélectionner à la souris
#   capture.sh                       -> demande la description (zenity), pratique en raccourci clavier
#
# Le numéro d'étape s'incrémente tout seul à partir des fichiers déjà présents.
# Raccourci conseillé (XFCE) : Paramètres > Clavier > Raccourcis > "capture.sh -w" sur Ctrl+Alt+P.
set -euo pipefail

REPO="${TP_REPO:-$HOME/crypto-chiffrement-tp}"
STATE="$HOME/.tp_current"

if [[ "${1:-}" == "tp" ]]; then
  [[ -n "${2:-}" ]] || { echo "usage: capture.sh tp <numero>" >&2; exit 1; }
  printf 'TP%02d\n' "$((10#$2))" > "$STATE"
  echo "TP courant : $(cat "$STATE")"
  exit 0
fi

MODE=full
case "${1:-}" in
  -w) MODE=window; shift ;;
  -s) MODE=select; shift ;;
esac

[[ -f "$STATE" ]] || { echo "Aucun TP courant. Lance d'abord : capture.sh tp <numero>" >&2; exit 1; }
TP="$(cat "$STATE")"

DESC="${*:-}"
if [[ -z "$DESC" ]] && command -v zenity >/dev/null; then
  DESC="$(zenity --entry --title="Capture $TP" --text="Description de l'étape :" 2>/dev/null || true)"
fi
[[ -n "$DESC" ]] || DESC="capture"
# slug : minuscules, sans accents, tirets
SLUG="$(printf '%s' "$DESC" | iconv -f utf-8 -t ascii//TRANSLIT 2>/dev/null | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g')"

DIR="$REPO/captures/$TP"
mkdir -p "$DIR"
LAST="$(find "$DIR" -maxdepth 1 -name "${TP}_etape*_*.png" -printf '%f\n' 2>/dev/null \
        | sed -E "s/^${TP}_etape([0-9]+)_.*/\1/" | sort -n | tail -1)"
STEP=$(( ${LAST:-0} + 1 ))
FILE="$DIR/${TP}_etape${STEP}_${SLUG}.png"

if command -v scrot >/dev/null; then
  case "$MODE" in
    full)   scrot "$FILE" ;;
    window) scrot -u "$FILE" ;;
    select) scrot -s "$FILE" ;;
  esac
elif command -v xfce4-screenshooter >/dev/null; then
  case "$MODE" in
    full)   xfce4-screenshooter -f -s "$FILE" ;;
    window) xfce4-screenshooter -w -s "$FILE" ;;
    select) xfce4-screenshooter -r -s "$FILE" ;;
  esac
else
  echo "Installe scrot : sudo apt install -y scrot" >&2; exit 1
fi

echo "$FILE"
[[ -z "${NO_NOTIFY:-}" ]] && command -v notify-send >/dev/null && notify-send "Capture $TP" "$(basename "$FILE")" || true
