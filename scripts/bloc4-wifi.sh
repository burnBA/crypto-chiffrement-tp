#!/usr/bin/env bash
# bloc4-wifi.sh : scenarios du Bloc 4 (Wi-Fi) sur le banc hwsim.
#
#   sudo ./bloc4-wifi.sh tp18   capture du 4-way handshake WPA2 (EAPOL)
#   sudo ./bloc4-wifi.sh tp19   WPA2 + trafic data, pour craquage + dechiffrement
#   sudo ./bloc4-wifi.sh tp20   WPA3-SAE : handshake Dragonfly, pas d'EAPOL exploitable
#   sudo ./bloc4-wifi.sh down   arret complet (hostapd, client, radios, netns)
#
# Tout est simule par mac80211_hwsim : aucune carte Wi-Fi physique, rien n'est
# emis par les ondes. Trafic 802.11 reel mais sur un medium radio virtuel.
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# CONF : dossier des configs hostapd/wpa_supplicant + hwsim-up.sh.
# Par defaut la disposition du depot (scripts/ et configs/wifi/) ; surchargeable
# par la variable d'environnement CONF (ex. banc de travail a plat sur Kali).
CONF="${CONF:-$HERE/../configs/wifi}"
[ -f "$CONF/hwsim-up.sh" ] || CONF="$HERE"
# Sortie : sous sudo, $HOME vaut /root. On ecrit dans le home de l'utilisateur
# appelant (kali) pour pouvoir rapatrier par scp, et on lui rend les fichiers.
OWNER="${SUDO_USER:-$(id -un)}"
OUT="${TP_OUT:-/home/$OWNER/tp-out}"
DATE_TP="$(date +%F)"
AP_IF=wlan0 ; STA_IF=wlan1 ; MON_IF=wlan2
APMAC="02:00:00:00:00:00"
RUN=/run/bloc4 ; mkdir -p "$RUN"

log(){ printf '\n\033[1;36m== %s ==\033[0m\n' "$*"; }

cap_start(){ # $1=fichier pcapng
  mkdir -p "$(dirname "$1")" ; rm -f "$1"
  # dumpcap abandonne les privileges root et ne peut pas ecrire dans /home :
  # on capture vers un fichier temporaire monde-inscriptible, deplace a l'arret.
  CAPTMP="$(mktemp /tmp/bloc4cap.XXXXXX.pcapng)" ; chmod 666 "$CAPTMP"
  nohup dumpcap -q -i "$MON_IF" -w "$CAPTMP" >"$RUN/dumpcap.log" 2>&1 &
  echo $! > "$RUN/cap.pid" ; sleep 2 ; echo "capture -> $1"
}
cap_stop(){ # $1=fichier pcapng
  sleep 1 ; kill "$(cat "$RUN/cap.pid" 2>/dev/null)" 2>/dev/null || true ; sleep 2
  if [ -s "$CAPTMP" ]; then
    mv "$CAPTMP" "$1" ; chown -R "$OWNER" "$(dirname "$1")" 2>/dev/null || true
    echo "paquets captures : $(tshark -r "$1" 2>/dev/null | wc -l)"
  else
    echo "ATTENTION : aucun paquet capture"; cat "$RUN/dumpcap.log" 2>/dev/null
  fi
}

ap_start(){ # $1=conf hostapd
  pkill -x hostapd 2>/dev/null || true ; sleep 1
  ip link set "$AP_IF" up
  nohup hostapd "$1" > "$RUN/hostapd.log" 2>&1 &
  echo $! > "$RUN/hostapd.pid"
  sleep 3 ; grep -q "AP-ENABLED\|Setup of interface done" "$RUN/hostapd.log" \
    && echo "AP LAB-WIFI active" || { echo "echec hostapd :"; tail -5 "$RUN/hostapd.log"; }
}

sta_connect(){ # $1=conf wpa_supplicant  -> dans le netns sta
  ip netns exec sta pkill -x wpa_supplicant 2>/dev/null || true ; sleep 1
  ip netns exec sta ip link set "$STA_IF" up
  ip netns exec sta nohup wpa_supplicant -i "$STA_IF" -c "$1" > "$RUN/wpa.log" 2>&1 &
  echo $! > "$RUN/wpa.pid"
}

wait_connected(){ # attend l'etat COMPLETED cote client
  for i in $(seq 1 15); do
    if ip netns exec sta wpa_cli -p /run/wpa_supplicant_sta -i "$STA_IF" status 2>/dev/null | grep -q "wpa_state=COMPLETED"; then
      echo "client associe et authentifie" ; return 0
    fi ; sleep 1
  done
  echo "client NON associe :" ; tail -8 "$RUN/wpa.log" ; return 1
}

down(){
  log "Arret du banc"
  ip netns exec sta pkill -x wpa_supplicant 2>/dev/null || true
  pkill -x hostapd 2>/dev/null || true
  kill "$(cat "$RUN/cap.pid" 2>/dev/null)" 2>/dev/null || true
  ip netns del sta 2>/dev/null || true
  modprobe -r mac80211_hwsim 2>/dev/null || true
  echo "banc arrete."
}

ensure_up(){ # (re)monte le banc si wlan2 absent
  if ! ip link show "$MON_IF" >/dev/null 2>&1; then
    log "Montage du banc hwsim" ; "$CONF/hwsim-up.sh"
  fi
}

case "${1:-}" in
tp18)
  ensure_up
  log "TP18 : capture du 4-way handshake WPA2"
  PCAP="$OUT/pcap/TP18/TP18_WPA2_4way_Handshake_${DATE_TP}.pcapng"
  ap_start "$CONF/hostapd-wpa2.conf"
  cap_start "$PCAP"                       # on capture AVANT l'association
  sta_connect "$CONF/sta-wpa2.conf"       # -> declenche le 4-way handshake EAPOL
  wait_connected
  sleep 2
  cap_stop "$PCAP"
  echo "--- trames EAPOL capturees ---"
  tshark -r "$PCAP" -Y eapol 2>/dev/null | sed 's/^/  /'
  ip netns exec sta pkill -x wpa_supplicant 2>/dev/null || true
  pkill -x hostapd 2>/dev/null || true
  echo "PCAP=$PCAP"
  ;;
tp19)
  ensure_up
  log "TP19 : WPA2 + trafic data (pour craquage et dechiffrement)"
  PCAP="$OUT/pcap/TP19/TP19_WPA2_Crack_Dechiffrement_${DATE_TP}.pcapng"
  ap_start "$CONF/hostapd-wpa2.conf"
  ip addr flush dev "$AP_IF" 2>/dev/null || true
  ip addr add 192.168.77.1/24 dev "$AP_IF"
  cap_start "$PCAP"                        # capture handshake + data dans un seul fichier
  sta_connect "$CONF/sta-wpa2.conf"
  wait_connected
  ip netns exec sta ip addr flush dev "$STA_IF" 2>/dev/null || true
  ip netns exec sta ip addr add 192.168.77.2/24 dev "$STA_IF"
  echo "--- ping chiffre client -> AP (sur l'air) ---"
  ip netns exec sta ping -c 5 192.168.77.1 | sed 's/^/  /'
  sleep 2
  cap_stop "$PCAP"
  echo "PCAP=$PCAP"
  ;;
tp20)
  ensure_up
  log "TP20 : WPA3-SAE (handshake Dragonfly)"
  PCAP="$OUT/pcap/TP20/TP20_WPA3_SAE_Observation_${DATE_TP}.pcapng"
  ap_start "$CONF/hostapd-wpa3.conf"
  cap_start "$PCAP"
  sta_connect "$CONF/sta-wpa3.conf"
  wait_connected
  sleep 2
  cap_stop "$PCAP"
  echo "--- trames d'authentification SAE (alg 3) ---"
  tshark -r "$PCAP" -Y "wlan.fixed.auth.alg == 3" 2>/dev/null | sed 's/^/  /'
  echo "--- trames EAPOL eventuelles (handshake de groupe seulement) ---"
  tshark -r "$PCAP" -Y eapol 2>/dev/null | sed 's/^/  /'
  ip netns exec sta pkill -x wpa_supplicant 2>/dev/null || true
  pkill -x hostapd 2>/dev/null || true
  echo "PCAP=$PCAP"
  ;;
down) down ;;
*) echo "usage: $0 {tp18|tp19|tp20|down}" ; exit 1 ;;
esac
