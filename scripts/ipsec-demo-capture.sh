#!/usr/bin/env bash
# ipsec-demo-capture.sh : capture « avant » ou « après » durcissement du tunnel IPsec du TP16, sur srv-app.
# Kali ne voit pas le trafic srv-app <-> rtr-lab sur le bridge : on capture donc sur srv-app (tcpdump).
# Lancement depuis le PC :  ssh srv-app 'sudo PHASE=avant bash -s' < scripts/ipsec-demo-capture.sh
#                           ssh srv-app 'sudo PHASE=apres bash -s' < scripts/ipsec-demo-capture.sh
# Scénario capturé :
#   1. négociation complète (IKE_SA_INIT en clair, IKE_AUTH chiffré) déclenchée par un ping site B -> site A
#   2. renouvellement forcé de la SA ESP (CREATE_CHILD_SA, avec un nouvel échange DH si la PFS est active)
#   3. tentative IKEv1 vers rtr-lab avec la bonne PSK et les bonnes identités : elle doit être refusée
#   4. (après seulement) tentative IKEv2 avec l'ancienne suite CBC/MODP 2048 : elle doit être refusée
# Résultat : /tmp/ipsec-demo/<phase>/ (pcapng + états swanctl/xfrm avec les clés ESP, lab uniquement)
set -uo pipefail
PHASE="${PHASE:?PHASE=avant ou PHASE=apres}"
OUT=/tmp/ipsec-demo/$PHASE; rm -rf "$OUT"; mkdir -p "$OUT"
PCAP=$OUT/IPSEC_${PHASE}_$(date +%F).pcapng
CHILD=site-b-vers-site-a
# Motif de 16 octets dans les pings, pour le retrouver une fois ESP déchiffré dans Wireshark
MOTIF="IPSEC-${PHASE^^}-2026"; MOTIF="${MOTIF:0:16}"
HEX=$(printf '%s' "$MOTIF" | od -An -tx1 | tr -d ' \n')

swanctl --terminate --ike rtr-lab >/dev/null 2>&1; sleep 2
tcpdump -q -i eth0 -w "$PCAP" 'host 10.10.10.1 and (udp port 500 or udp port 4500 or esp)' 2>/dev/null &
TD=$!; sleep 2

echo "== 1. négociation IKEv2 déclenchée par le trafic (motif $MOTIF)"
ping -c 5 -i 0.5 -I 10.50.2.1 -p "$HEX" 10.50.1.1 | tail -2
swanctl --list-sas > "$OUT/1-sa-initiale.txt" 2>/dev/null
ip xfrm state > "$OUT/1-xfrm-initial.txt"

echo "== 2. renouvellement forcé de la SA ESP (CREATE_CHILD_SA)"
swanctl --rekey --child "$CHILD" >/dev/null 2>&1; sleep 3
ping -c 3 -i 0.5 -I 10.50.2.1 -p "$HEX" 10.50.1.1 | tail -2
swanctl --list-sas > "$OUT/2-sa-apres-rekey.txt" 2>/dev/null
ip xfrm state > "$OUT/2-xfrm-apres-rekey.txt"

echo "== 3. tentative IKEv1 (Main Mode, PSK correcte) vers rtr-lab"
cat > /etc/swanctl/conf.d/zz-test-ikev1.conf <<'S'
connections {
  test-ikev1 {
    version = 1
    local_addrs = 10.10.10.10
    remote_addrs = 10.10.10.1
    proposals = aes256-sha256-modp2048
    local  { auth = psk
             id = 10.10.10.10 }
    remote { auth = psk
             id = 10.10.10.1 }
    children { test-ikev1 { local_ts = 10.50.2.0/24
                            remote_ts = 10.50.1.0/24 } }
  }
}
S
swanctl --load-conns >/dev/null 2>&1   # conf.d : rtr-lab (IKEv2) + test-ikev1
timeout 25 swanctl --initiate --ike test-ikev1 --timeout 15 > "$OUT/3-tentative-ikev1.txt" 2>&1
echo "code retour swanctl --initiate : $?" >> "$OUT/3-tentative-ikev1.txt"
swanctl --terminate --ike test-ikev1 >/dev/null 2>&1
rm -f /etc/swanctl/conf.d/zz-test-ikev1.conf
swanctl --load-conns >/dev/null 2>&1   # retire test-ikev1
grep -E 'IKE_SA|NO_PROPOSAL|INVALID|failed|establishing|sending|received' "$OUT/3-tentative-ikev1.txt" | grep -v '^plugin' | tail -8

if [[ $PHASE == apres ]]; then
  echo "== 4. tentative IKEv2 avec l'ancienne suite (AES-CBC / SHA-256 / MODP 2048) : doit être refusée"
  sed -e 's/test-ikev1/test-ancienne-suite/g' -e 's/version = 1/version = 2/' > /etc/swanctl/conf.d/zz-test-ancienne.conf <<'S'
connections {
  test-ikev1 {
    version = 1
    local_addrs = 10.10.10.10
    remote_addrs = 10.10.10.1
    proposals = aes256-sha256-modp2048
    local  { auth = psk
             id = 10.10.10.10 }
    remote { auth = psk
             id = 10.10.10.1 }
    children { test-ikev1 { local_ts = 10.50.2.0/24
                            remote_ts = 10.50.1.0/24 } }
  }
}
S
  swanctl --load-conns >/dev/null 2>&1
  timeout 25 swanctl --initiate --ike test-ancienne-suite --timeout 15 > "$OUT/4-tentative-ancienne-suite.txt" 2>&1
  echo "code retour swanctl --initiate : $?" >> "$OUT/4-tentative-ancienne-suite.txt"
  swanctl --terminate --ike test-ancienne-suite >/dev/null 2>&1
  rm -f /etc/swanctl/conf.d/zz-test-ancienne.conf
  swanctl --load-conns >/dev/null 2>&1
  grep -E 'NO_PROPOSAL|failed|initiating|received' "$OUT/4-tentative-ancienne-suite.txt" | grep -v '^plugin' | tail -6
fi

sleep 1; kill $TD; sleep 1
swanctl --list-conns > "$OUT/0-config.txt" 2>/dev/null
chmod 644 "$OUT"/*
ls -l "$OUT"
