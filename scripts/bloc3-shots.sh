#!/usr/bin/env bash
# bloc3-shots.sh : captures d'écran Wireshark des TP12 à TP17 (sur Kali, après bloc3-trafic.sh).
#   bloc3-shots.sh tp12|tp13|tp14|tp15|tp16|tp17
# Disposition : liste des paquets en haut, détails en dessous (sans le panneau des octets), séparateur
# remonté à y=260 ; dans les détails, une ligne = 14 px, la 1re ligne est à y=270.
set -uo pipefail
source "$(dirname "$0")/tp-lib.sh"
WS="$HOME/.config/wireshark"
LAY="-o gui.layout_type:1 -o gui.layout_content_3:NONE"
UP="drag:640,496,640,260"
L4=312 L5=326 L6=340 L7=354   # lignes 4 à 7 du panneau des détails (ex. L5 = 5e couche)
neuf() { rm -f "$TP_OUT/captures/$1"/*.png; }

tp12() {
  neuf TP12
  SHOT_OPTS="$LAY" shot TP12 "tls" 0 "handshakes tls 1.3 puis tls 1.2"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 Right Down Down Right Down Down Down Down Right $(printf 'Down %.0s' {1..12})Right" \
    shot TP12 "tls.handshake.type==1" 8 "client hello sni srv lab local en clair"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 Right Down Down Right Down Down Down Down Right" \
    shot TP12 "tcp.stream==0 && tls" 10 "tls 1.3 server hello puis certificat chiffre"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 Right Down Down Down shift+Right" \
    shot TP12 "tcp.stream==1 && tls" 34 "tls 1.2 certificat en clair"
}

tp13() {
  neuf TP13
  local K="-o tls.keylog_file:$TP_OUT/tls/sslkeys.log"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" \
    shot TP13 "tcp.stream==2 && tls" 57 "sans cles application data illisible"
  SHOT_OPTS="$LAY $K" SHOT_KEYS="$UP click:300,$L7 shift+Right" \
    shot TP13 "http" 57 "avec sslkeylog post login visible"
  SHOT_OPTS="$LAY $K" SHOT_KEYS="ctrl+alt+shift+h" \
    shot TP13 "http" 57 "follow http stream dechiffre"
}

tp14() {
  neuf TP14
  local D="-d tcp.port==8443,tls -d tcp.port==9443,tls"
  rm -f "$WS/rsa_keys"
  SHOT_OPTS="$LAY $D" SHOT_KEYS="$UP click:300,$L5 Right Down Down Right Down Down Down Down Right" \
    shot TP14 "tls.handshake.type==2" 10 "rsa server hello sans server key exchange"
  SHOT_OPTS="$LAY $D" SHOT_KEYS="$UP click:300,$L5 Right Down Down Right Down Down Down Down Right" \
    shot TP14 "tls.handshake.type==16" 12 "rsa client key exchange premaster chiffre rsa"
  SHOT_OPTS="$LAY $D" SHOT_KEYS="$UP click:300,$L5 Right Down Down Down Down shift+Right" \
    shot TP14 "tcp.stream==1 && tls.handshake" 30 "ecdhe server key exchange cle ephemere x25519"
  # Clé privée du serveur chargée (Préférences > RSA Keys) : seule la session RSA se déchiffre
  echo "\"$TP_OUT/tls/srv.key\",\"\"" > "$WS/rsa_keys"
  SHOT_OPTS="$LAY $D" SHOT_KEYS="$UP click:300,$L7 shift+Right" \
    shot TP14 "http or tls.app_data" 14 "cle privee serveur rsa dechiffre ecdhe reste chiffre"
  rm -f "$WS/rsa_keys"
}

tp15() {
  neuf TP15
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" shot TP15 "ssh" 8 "kexinit client algorithmes proposes"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" shot TP15 "ssh" 11 "kex reply cle hote ed25519 et new keys"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" shot TP15 "ssh" 22 "authentification par cle dans un paquet chiffre"
}

tp16() {
  neuf TP16
  rm -f "$WS/esp_sa"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 Right" shot TP16 "isakmp or esp" 1 "ike sa init propositions en clair"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L4 shift+Right" shot TP16 "isakmp or esp" 5 "esp chiffre sans les cles"
  cp "$TP_OUT/tp16/esp_sa" "$WS/esp_sa"   # SA ESP du lab (ip xfrm state) : Préférences > Protocols > ESP
  # ici on garde le panneau des octets : il affiche l'onglet « Decrypted Data » (motif du ping lisible)
  SHOT_OPTS="-o gui.layout_type:1 -o esp.enable_encryption_decode:TRUE" SHOT_KEYS="click:300,461 shift+Right click:300,433 Right click:300,517" \
    shot TP16 "esp" 5 "esp dechiffre paquet ip interne et ping visible"
  rm -f "$WS/esp_sa"
}

tp17() {
  neuf TP17
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" shot TP17 "wg" 1 "handshake initiation type 1"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" shot TP17 "wg" 2 "handshake response type 2"
  SHOT_OPTS="$LAY" SHOT_KEYS="$UP click:300,$L5 shift+Right" shot TP17 "wg" 3 "transport data type 4 chiffre"
}

"${1:?tp12|tp13|tp14|tp15|tp16|tp17}"
