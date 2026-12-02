#!/usr/bin/env bash
# tp-lib.sh : fonctions communes aux TP, sur Kali.
#   source ~/crypto-chiffrement-tp/scripts/tp-lib.sh
#   cap_start TP02 ARP_Requete_Reponse   -> démarre dumpcap sur eth0
#   cap_stop                             -> arrête et affiche le chemin du pcapng
#   shot TP02 "arp" 3 "requete arp broadcast"   -> ouvre Wireshark (filtre, paquet n°3) et fait la capture d'écran
#   SHOT_KEYS="ctrl+Right" shot ...      -> envoie des touches à Wireshark avant la capture
#   SHOT_OPTS="-o tls.keylog_file:..." shot ...  -> options Wireshark en plus (clés de déchiffrement...)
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
  local pcap; pcap="$(ls -t "$TP_OUT"/pcap/"$tp"/*"${SHOT_PCAP:-}"*.pcapng | head -1)"  # SHOT_PCAP=motif pour choisir le fichier
  local args=(-r "$pcap")
  [[ -n "$filtre" ]] && args+=(-Y "$filtre")
  [[ "$num" != 0 ]] && args+=(-g "$num")
  # SHOT_OPTS : options Wireshark en plus, ex. "-o tls.keylog_file:/chemin -d tcp.port==8443,tls"
  [[ -n "${SHOT_OPTS:-}" ]] && eval "args+=($SHOT_OPTS)"
  pkill -x wireshark 2>/dev/null; sleep 1
  nohup wireshark "${args[@]}" >/dev/null 2>&1 &
  sleep 7
  local w; w="$(xdotool search --onlyvisible --class wireshark 2>/dev/null | tail -1)"
  [[ -n "$w" ]] && xdotool windowactivate "$w" windowmove "$w" 0 0 windowsize "$w" 100% 100% 2>/dev/null || true
  sleep 1
  # SHOT_KEYS : actions envoyées à Wireshark avant la capture, séparées par des espaces :
  #   touche xdotool ("ctrl+alt+shift+h" = Follow HTTP Stream, "shift+Right" = déplier le sous-arbre)
  #   ou click:X,Y (clic gauche aux coordonnées écran, fenêtre maximisée en 1280x800)
  #   ou drag:X1,Y1,X2,Y2 (glisser, pour agrandir le panneau des détails)
  #   ou wheel:X,Y,N (faire défiler un panneau de N crans vers le bas)
  if [[ -n "${SHOT_KEYS:-}" && -n "$w" ]]; then
    echo "$SHOT_KEYS" | tr ' ' '\n' | while read -r k; do
      case "$k" in
        click:*) local xy="${k#click:}"; xdotool mousemove "${xy%,*}" "${xy#*,}" click 1 ;;
        wheel:*) local w3; IFS=, read -ra w3 <<< "${k#wheel:}"  # wheel:X,Y,N (N crans de molette vers le bas)
                xdotool mousemove "${w3[0]}" "${w3[1]}" click --repeat "${w3[2]}" --delay 80 5 ;;
        drag:*) local c; IFS=, read -ra c <<< "${k#drag:}"   # drag:X1,Y1,X2,Y2 (ex. séparateur de panneaux)
                xdotool mousemove "${c[0]}" "${c[1]}" mousedown 1 mousemove "${c[2]}" "${c[3]}" mouseup 1 ;;
        *) xdotool key --window "$w" "$k" ;;
      esac
      sleep 1
    done
    xdotool mousemove 1270 790
    sleep "${SHOT_WAIT:-1}"
  fi
  capture.sh tp "${tp#TP}" >/dev/null
  NO_NOTIFY=1 TP_REPO="$TP_OUT" capture.sh "$desc"
  pkill -x wireshark 2>/dev/null || true
}
