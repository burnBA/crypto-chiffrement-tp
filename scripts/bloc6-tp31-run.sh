#!/usr/bin/env bash
# bloc6-tp31-run.sh : scenarios du projet final + capture + dechiffrement (sur kali-tp)
#   bloc6-tp31-run.sh capture   -> capture chiffree (5 sessions) + fichier de cles tp31.keys
#   bloc6-tp31-run.sh dechiffre -> TP31_Projet_Final_Dechiffre.pcapng (cles injectees) + exports texte
#   bloc6-tp31-run.sh shots     -> captures d'ecran Wireshark
set -uo pipefail
D="$(dirname "$0")"; [[ -f "$D/tp-lib.sh" ]] || D=~/crypto-chiffrement-tp/scripts
source "$D/tp-lib.sh"
CLIENT="$(dirname "$0")/bloc6-tp31-client.py"; [[ -f "$CLIENT" ]] || CLIENT=~/tp-out/bloc6/client.py
P="$TP_OUT/pcap/TP31"; KEYS="$P/tp31.keys"
CHIFFRE="$P/TP31_Projet_Final_Chiffre.pcapng"; CLAIR="$P/TP31_Projet_Final_Dechiffre.pcapng"
T27=~/tp-out/bloc5/tp27

capture() {
  mkdir -p "$P"; rm -f "$P"/*
  # seul le trafic du projet (port 4443 vers srv-app) : aucune machine exterieure au labo dans la capture
  CAPFILTER="host 10.10.10.10 and tcp port 4443" cap_start TP31 Projet_Final_Chiffre >/dev/null
  export SSLKEYLOGFILE="$KEYS"
  python3 "$CLIENT" etudiant      # 1. session legitime : TLS 1.3 + TLS mutuel, 4 requetes API
  python3 "$CLIENT" intrus        # 2. certificat client revoque (CRL) -> 400
  python3 "$CLIENT" sans-cert     # 3. pas de certificat client -> 400
  python3 "$CLIENT" tls12         # 4. client force en TLS 1.2 -> alerte protocol_version
  unset SSLKEYLOGFILE
  cap_stop >/dev/null
  mv "$(cat "$TP_OUT/.pcap.cur")" "$CHIFFRE"
  # 5. faux serveur presentant l'ancien certificat revoque (serie 1000) : hors capture (loopback)
  (openssl s_server -quiet -tls1_3 -accept 4444 -cert $T27/srv.crt -key $T27/srv.key -cert_chain $T27/int.crt -www >/dev/null 2>&1 &)
  sleep 1; python3 "$CLIENT" srv-revoque; pkill -f "s_server -quiet -tls1_3 -accept 4444"
  capinfos -c "$CHIFFRE" | tail -1; echo "cles : $(wc -l < "$KEYS") lignes ($(grep -c ^CLIENT_TRAFFIC "$KEYS") sessions)"
}

dechiffre() {
  # Les secrets sont INJECTES dans le pcapng (bloc DSB) : Wireshark dechiffre sans configuration
  editcap --inject-secrets "tls,$KEYS" "$CHIFFRE" "$CLAIR"
  echo "--- sans les cles : ce que voit un attaquant ---"
  tshark -r "$CHIFFRE" -Y 'tls' -T fields -e frame.number -e tcp.stream -e _ws.col.Info | head -40
  echo "--- avec les cles : requetes HTTP ---"
  tshark -r "$CLAIR" -Y 'http' -T fields -e frame.number -e tcp.stream -e _ws.col.Info
  tshark -r "$CLAIR" -Y 'http' -T fields -e frame.number -e http.file_data > "$P/TP31_http_dechiffre.txt"
  tshark -r "$CLAIR" -q -z follow,http,ascii,0 > "$P/TP31_follow_stream0.txt"
  echo "--- handshake du flux 0 (dechiffre) ---"
  tshark -r "$CLAIR" -Y 'tcp.stream==0 && tls.handshake' -T fields -e frame.number -e tls.handshake.type -e _ws.col.Info
}

WS="$HOME/.config/wireshark"
LAY="-o gui.layout_type:1 -o gui.layout_content_3:NONE"
UP="drag:640,496,640,260"
shots() {   # numeros de trame de la capture du 02/12 (flux 0 = session etudiant)
  rm -f "$TP_OUT/captures/TP31"/*.png
  local O="$LAY -d tcp.port==4443,tls"
  SHOT_PCAP=Chiffre SHOT_OPTS="$O" shot TP31 "tls" 0 "capture chiffree handshake puis application data"
  SHOT_PCAP=Chiffre SHOT_OPTS="$O" SHOT_KEYS="$UP click:300,326 shift+Right wheel:640,600,12"     shot TP31 "tcp.stream==0 && tls" 4 "client hello tls 1.3 sni et key share"
  SHOT_PCAP=Chiffre SHOT_OPTS="$O" SHOT_KEYS="$UP click:300,326 shift+Right"     shot TP31 "tcp.stream==0 && tls" 13 "sans cles application data opaque"
  SHOT_PCAP=Dechiffre SHOT_OPTS="$O" shot TP31 "tls.handshake or http or tls.alert_message" 0 "dechiffre handshake complet et requetes http"
  SHOT_PCAP=Dechiffre SHOT_OPTS="$O" SHOT_KEYS="$UP click:300,326 shift+Right"     shot TP31 "tcp.stream==0 && tls.handshake" 8 "certificat client etudiant dechiffre"
  SHOT_PCAP=Dechiffre SHOT_OPTS="$O" SHOT_KEYS="$UP click:300,368 shift+Right"     shot TP31 "tcp.stream==0 && http" 13 "post api messages en clair apres dechiffrement"
  SHOT_PCAP=Dechiffre SHOT_OPTS="$O" SHOT_KEYS="ctrl+alt+shift+h" SHOT_WAIT=3     shot TP31 "tcp.stream==0 && http" 9 "follow http stream session etudiant"

}

"${1:?capture|dechiffre|shots}"
