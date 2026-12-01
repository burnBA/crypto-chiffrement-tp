#!/bin/bash
set +e
cd ~/tp-out/bloc5/tp30
# certificat serveur rapide
openssl req -x509 -newkey rsa:2048 -keyout tls.key -out tls.crt -days 30 -nodes -subj "/CN=srv.lab.local" 2>/dev/null
# capture loopback
sudo pkill -f "s_server.*4443" 2>/dev/null; sleep 1
sudo rm -f pqc_tls.pcap
sudo tcpdump -i lo -w pqc_tls.pcap "tcp port 4443" 2>/dev/null &
TCPD=$!
sleep 1
# serveur TLS 1.3 avec groupe hybride post-quantique
openssl s_server -accept 4443 -cert tls.crt -key tls.key -tls1_3 -groups X25519MLKEM768 -www -quiet 2>/dev/null &
SRV=$!
sleep 1
echo "===== Handshake TLS 1.3 avec X25519MLKEM768 (hybride classique+PQC) ====="
echo -e "GET / HTTP/1.0\r\n\r" | timeout 8 openssl s_client -connect 127.0.0.1:4443 -tls1_3 -groups X25519MLKEM768 2>/dev/null \
  | grep -iE "Negotiated TLS1.3 group|Protocol|Cipher    " | head -4
sleep 1
sudo kill $SRV 2>/dev/null; sudo kill $TCPD 2>/dev/null; sleep 1
sudo chown kali:kali pqc_tls.pcap 2>/dev/null
echo "===== Taille du key_share dans le ClientHello (PQC = gros) ====="
tshark -r pqc_tls.pcap -Y "tls.handshake.type==1" -T fields -e tls.handshake.extensions_key_share_group -e tls.record.length 2>/dev/null | head -2
echo "--- groupes proposes (0x11ec = X25519MLKEM768) ---"
tshark -r pqc_tls.pcap -Y "tls.handshake.type==1" -V 2>/dev/null | grep -iE "Supported Group:|Key Share Entry: Group:" | head -6
echo "pcap : $(ls -l pqc_tls.pcap 2>/dev/null | awk '{print $5}') octets"
