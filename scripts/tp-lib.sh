#!/usr/bin/env bash
# tp-lib.sh : fonctions communes aux TP, sur Kali.
#   source ~/crypto-chiffrement-tp/scripts/tp-lib.sh
#   cap_start TP02 ARP_Requete_Reponse   -> démarre dumpcap sur eth0
#   cap_stop                             -> arrête et affiche le chemin du pcapng
#   shot TP02 "arp" 3 "requete arp broadcast"   -> ouvre Wireshark (filtre, paquet n°3) et fait la capture d'écran
# Les sorties vont dans ~/tp-out (pcap/ et captures/), hors du dépôt, puis sont rapatriées sur le PC.
export TP_OUT="${TP_OUT:-$HOME/tp-out}"
export DISPLAY="${DISPLAY:-:0}" XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
IFACE="${IFACE:-eth0}"
DATE_TP="$(date +%F)"
mkdir -p "$TP_OUT/pcap"

cap_start() {  # $1=TPxx  $2=Sujet
  local tp="$1" sujet="$2"
  mkdir -p "$TP_OUT/pcap/$tp"
  PCAP="$TP_OUT/pcap/$tp/${tp}_${sujet}_${DATE_TP}.pcapng"
  rm -f "$PCAP"
  nohup dumpcap -q -i "$IFACE" -f "${CAPFILTER:-not (host 10.10.10.254 and tcp port 22)}" -w "$PCAP" >/dev/null 2>&1 &
  echo $! > "$TP_OUT/.dumpcap.pid"
  echo "$PCAP" > "$TP_OUT/.pcap.cur"
  sleep 2
  echo "capture -> $PCAP"
}

cap_stop() {
  sleep 1
  kill "$(cat "$TP_OUT/.dumpcap.pid")" 2>/dev/null || true
  sleep 1
  PCAP="$(cat "$TP_OUT/.pcap.cur")"
  capinfos -c -d "$PCAP" 2>/dev/null | tail -2
  echo "$PCAP"
}

shot() {  # $1=TPxx $2=filtre d'affichage $3=n° de paquet à sélectionner (0=aucun) $4=description
  local tp="$1" filtre="$2" num="${3:-0}" desc="$4"
  local pcap; pcap="$(ls -t "$TP_OUT"/pcap/"$tp"/*.pcapng | head -1)"
  local args=(-r "$pcap")
  [[ -n "$filtre" ]] && args+=(-Y "$filtre")
  [[ "$num" != 0 ]] && args+=(-g "$num")
  pkill -x wireshark 2>/dev/null; sleep 1
  nohup wireshark "${args[@]}" >/dev/null 2>&1 &
  sleep 7
  local w; w="$(xdotool search --onlyvisible --class wireshark 2>/dev/null | tail -1)"
  [[ -n "$w" ]] && xdotool windowactivate "$w" windowmove "$w" 0 0 windowsize "$w" 100% 100% 2>/dev/null || true
  sleep 1
  capture.sh tp "${tp#TP}" >/dev/null
  NO_NOTIFY=1 TP_REPO="$TP_OUT" capture.sh "$desc"
  pkill -x wireshark 2>/dev/null || true
}
