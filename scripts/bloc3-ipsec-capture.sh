#!/usr/bin/env bash
# TP16 : capture du tunnel IPsec sur srv-app (Kali ne voit pas le trafic srv-app <-> rtr-lab sur le bridge).
# Lancement depuis le PC :  ssh srv-app 'sudo bash -s' < scripts/bloc3-ipsec-capture.sh
# Résultat : /tmp/tp16/ (pcapng + états xfrm avec les clés ESP, lab uniquement)
set -uo pipefail
OUT=/tmp/tp16; rm -rf $OUT; mkdir -p $OUT
PCAP=$OUT/TP16_IPsec_ESP_Dechiffrement_$(date +%F).pcapng
swanctl --terminate --ike rtr-lab >/dev/null 2>&1; sleep 2
tcpdump -q -i eth0 -w $PCAP 'host 10.10.10.1 and (udp port 500 or udp port 4500 or esp)' 2>/dev/null &
TD=$!; sleep 2
# Le premier paquet vers le site A déclenche la négociation (start_action = trap)
# Motif de remplissage du ping = « LAB-IPSEC-TP16! » en hexadécimal, pour le retrouver une fois déchiffré
ping -c 5 -I 10.50.2.1 -p 4c41422d49505345432d54503136 10.50.1.1
sleep 1
kill $TD; sleep 1
swanctl --list-sas > $OUT/swanctl-list-sas.txt
ip xfrm state > $OUT/ip-xfrm-state.txt
ip xfrm policy > $OUT/ip-xfrm-policy.txt
chmod 644 $OUT/*
ls -l $OUT
