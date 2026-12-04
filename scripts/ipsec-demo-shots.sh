#!/usr/bin/env bash
# ipsec-demo-shots.sh : captures d'écran Wireshark avant/après durcissement IPsec (sur Kali).
#   TP_OUT=~/tp-out/ipsec-demo ipsec-demo-shots.sh avant|apres
# Pré-requis : ~/tp-out/ipsec-demo/pcap/TP16/IPSEC_{avant,apres}_*.pcapng et esp_sa_{avant,apres}
# (générés par ipsec-demo-capture.sh sur srv-app puis xfrm2esp_sa.py).
# Disposition : liste des paquets réduite en haut, détails en dessous (sans panneau des octets).
set -uo pipefail
source "$(dirname "$0")/tp-lib.sh"
WS="$HOME/.config/wireshark"
LAY="-o gui.layout_type:1 -o gui.layout_content_3:NONE"
# Le glisser du séparateur (drag:) ne marche plus de façon fiable : on fixe la hauteur de la liste des
# paquets et le zoom de la police dans ~/.config/wireshark/recent avant chaque ouverture
# (fichier sauvegardé puis restauré à la fin).
#   liste 110 px, zoom 0  : lignes de détails tous les 17 px, Frame y=267, 4e ligne y=318, 5e y=335
#   liste 60 px,  zoom -4 : lignes tous les 12 px, Frame y=221, 5e ligne y=269 (toute la proposition IKE tient)
L4=318 L5=335 Z5=269
cp "$WS/recent" "$WS/recent.bak-ipsec"
trap 'cp "$WS/recent.bak-ipsec" "$WS/recent"; rm -f "$WS/esp_sa"' EXIT
petit() {  # $1 = zoom de la police (0 = normal), $2 = hauteur de la liste des paquets en px
  sed -i -e "s/^gui.geometry_main_upper_pane:.*/gui.geometry_main_upper_pane: ${2:-110}/" \
         -e "/^gui.geometry_main_master_split/d" \
         -e "s/^gui.zoom_level:.*/gui.zoom_level: ${1:-0}/" "$WS/recent"
}
DOWN9="Down Down Down Down Down Down Down Down Down"

phase() {  # $1 = avant|apres
  local p="$1"
  rm -f "$WS/esp_sa"
  # IKE_SA_INIT : charge utile SA (propositions d'algorithmes) entièrement dépliée
  petit -4 60
  SHOT_PCAP="$p" SHOT_OPTS="$LAY" SHOT_KEYS="click:300,$Z5 Right $DOWN9 shift+Right wheel:640,500,4" \
    shot TP16 "isakmp" 1 "$p ike sa init proposition"
  # ESP déchiffré avec les clés de SA du lab : en-tête ESP + paquet IP interne + ICMP (motif du ping)
  cp "$TP_OUT/esp_sa_$p" "$WS/esp_sa"
  petit
  SHOT_PCAP="$p" SHOT_OPTS="$LAY -o esp.enable_encryption_decode:TRUE" \
  SHOT_KEYS="click:300,$L4 shift+Right End Right Down Down Down Down Down Down Down" \
    shot TP16 "esp" 5 "$p esp dechiffre"
  rm -f "$WS/esp_sa"
  # Tentative IKEv1 (Main Mode) : réponse Informational avec la notification NO-PROPOSAL-CHOSEN
  SHOT_PCAP="$p" SHOT_OPTS="$LAY" SHOT_KEYS="click:300,$L5 shift+Right" \
    shot TP16 "isakmp.version==0x10" 24 "$p tentative ikev1 refusee no proposal chosen"
  if [[ $p == apres ]]; then
    # IKEv2 avec l'ancienne suite (AES-CBC / SHA-256 / MODP 2048) : refusée par rtr-lab durci
    SHOT_PCAP="$p" SHOT_OPTS="$LAY" SHOT_KEYS="click:300,$L5 shift+Right" \
      shot TP16 "frame.number>=25" 26 "apres ancienne suite cbc modp2048 refusee"
  fi
}
phase "${1:?avant|apres}"
