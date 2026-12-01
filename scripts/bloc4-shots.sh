#!/usr/bin/env bash
# bloc4-shots.sh : captures d'ecran Wireshark des TP18 a TP20 (sur Kali).
#   bloc4-shots.sh tp18|tp19|tp20
# Disposition : liste des paquets en haut, details en dessous (sans panneau octets),
# separateur remonte a y=260 ; dans les details, une ligne = 14 px, 1re ligne a y=270.
set -uo pipefail
source "$(dirname "$0")/tp-lib.sh"
LAY="-o gui.layout_type:1 -o gui.layout_content_3:NONE"
UP="drag:640,496,640,260"
neuf() { rm -f "$TP_OUT/captures/$1"/*.png; }

# Lignes du panneau de details apres le drag UP (1 ligne = 14 px, 1re a y=270) :
#   270 Frame | 284 Radiotap | 298 802.11 radio | 312 couche MAC 802.11
#   326 couche applicative (Wireless Management / LLC) | 340 802.1X Authentication
APP=300,326 ; DOT1X=300,340

tp18() {
  neuf TP18
  # 1. Les 4 messages EAPOL du 4-way handshake dans la liste
  SHOT_OPTS="$LAY" shot TP18 "eapol" 0 "4way handshake wpa2 messages 1 a 4"
  # 2. Message 1/4 deplie : couche 802.1X Authentication (WPA Key, ANonce)
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:$DOT1X shift+Right" \
    shot TP18 "eapol" 1 "message 1 anonce de l ap"
  # 3. Beacon WPA2 : RSN AKM=PSK, CCMP, PMF non requis
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:$APP shift+Right" \
    shot TP18 "wlan.fc.type_subtype==0x08" 1 "beacon rsn wpa2 psk ccmp"
}

tp19() {
  neuf TP19
  # 1. Trames Data 802.11 chiffrees (protected) dans la capture brute
  SHOT_PCAP="WPA2" SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,312 shift+Right" \
    shot TP19 "wlan.fc.protected==1 && wlan.fc.type==2" 1 "trames data 802.11 chiffrees avant craquage"
  # 2. Apres airdecap : trames Ethernet/IP en clair (ICMP ping). Couches : Frame/Ethernet/IP/ICMP
  SHOT_PCAP="dec" SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,298 shift+Right" \
    shot TP19 "icmp" 4 "ping dechiffre apres airdecap cle labo2026"
}

tp20() {
  neuf TP20
  # 1. Authentification SAE : Commit et Confirm (couche Wireless Management)
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:$APP shift+Right" \
    shot TP20 "wlan.fixed.auth.alg==3" 1 "sae commit confirm dragonfly"
  # 2. Beacon WPA3 : RSN AKM=SAE, PMF requis
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:$APP shift+Right" \
    shot TP20 "wlan.fc.type_subtype==0x08" 1 "beacon rsn wpa3 sae pmf requis"
}

for a in "$@"; do "$a"; done
echo "captures -> $TP_OUT/captures/"
