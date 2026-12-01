#!/usr/bin/env bash
# bloc3-trafic.sh : génère et capture le trafic des TP12 à TP17 depuis Kali.
#   bloc3-trafic.sh tp12|tp13|tp14|tp15|tp17
# (TP16 : la capture IPsec se fait sur srv-app, voir configs/srv-app/bloc3-ipsec.sh)
# Prérequis : ~/tp-out/tls/lab-ca.pem (CA du lab), et pour TP17 /etc/wireguard/wg0.conf.
# Compte de test du lab (énoncé) : etudiant / Test123!  -- jamais réutilisé hors du lab.
set -uo pipefail
source "$(dirname "$0")/tp-lib.sh"
SRV=10.10.10.10 NOM=srv.lab.local U=etudiant P='Test123!'
TLS="$TP_OUT/tls" CA="$TP_OUT/tls/lab-ca.pem"
unset SSLKEYLOGFILE

tp12() {  # même requête en TLS 1.3 puis en TLS 1.2, avec openssl s_client
  cap_start TP12 TLS_Handshake_Anatomie
  for v in 1_3 1_2; do
    printf 'GET / HTTP/1.1\r\nHost: %s\r\nConnection: close\r\n\r\n' $NOM |
      openssl s_client -connect $NOM:443 -servername $NOM -CAfile "$CA" -tls$v -ign_eof \
      > "$TLS/tp12_s_client_tls$v.txt" 2>&1
    sleep 2
  done
  cap_stop
}

tp13() {  # curl écrit les secrets de session dans SSLKEYLOGFILE
  rm -f "$TLS/sslkeys.log"
  cap_start TP13 TLS_Dechiffrement_SSLKEYLOG
  export SSLKEYLOGFILE="$TLS/sslkeys.log"
  curl -s --http1.1 --cacert "$CA" https://$NOM/; sleep 1
  curl -s --http1.1 --cacert "$CA" https://$NOM/secret.txt; sleep 1
  curl -s --http1.1 --cacert "$CA" -d "login=$U&password=$P" https://$NOM/login
  unset SSLKEYLOGFILE
  cap_stop
  cut -c1-40 "$TLS/sslkeys.log"
}

tp14() {  # TLS 1.2 : RSA pur (port 8443) puis ECDHE (port 9443), même requête, sans keylog
  cap_start TP14 TLS_RSA_vs_ECDHE
  curl -s --http1.1 --cacert "$CA" --tls-max 1.2 --ciphers AES256-GCM-SHA384 \
    -d "login=$U&password=$P" https://$NOM:8443/login; sleep 2
  curl -s --http1.1 --cacert "$CA" --tls-max 1.2 --ciphers ECDHE-RSA-AES256-GCM-SHA384 \
    -d "login=$U&password=$P" https://$NOM:9443/login
  cap_stop
}

tp15() {  # clé Ed25519, première connexion (empreinte), puis session authentifiée par clé
  local d="$TP_OUT/tp15" k="$HOME/.ssh/lab_ed25519"
  mkdir -p "$d"; rm -f "$d/known_hosts" "$k" "$k.pub"
  ssh-keygen -q -t ed25519 -C etudiant@lab -f "$k" -N '' && ssh-keygen -lf "$k.pub" | tee "$d/cle-client.txt"
  # ssh-copy-id avec un known_hosts vide : la question « Are you sure... » montre l'empreinte du serveur
  expect > "$d/ssh-copy-id.txt" 2>&1 <<X
set timeout 30
spawn ssh-copy-id -i $k.pub -o UserKnownHostsFile=$d/known_hosts -o StrictHostKeyChecking=ask $U@$SRV
expect "(yes/no" { send "yes\r" }
expect "password:" { send "$P\r" }
expect eof
X
  cap_start TP15 SSH_Auth_Cle_Publique
  ssh -v -i "$k" -o IdentitiesOnly=yes -o PasswordAuthentication=no -o UserKnownHostsFile="$d/known_hosts" \
    $U@$SRV 'whoami; hostname; ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub' > "$d/session.txt" 2> "$d/ssh-v.txt"
  cap_stop
  cat "$d/session.txt"
}

tp17() {  # tunnel WireGuard Kali (10.99.0.2) <-> srv-app (10.99.0.1)
  sudo wg-quick down wg0 >/dev/null 2>&1
  cap_start TP17 WireGuard_Handshake
  sudo wg-quick up wg0
  ping -c 3 10.99.0.1
  curl -s http://10.99.0.1/ | head -3
  sudo wg show wg0 | grep -vi 'private' > "$TP_OUT/tp17-wg-show.txt"
  cap_stop
  sudo wg-quick down wg0
}

"${1:?tp12|tp13|tp14|tp15|tp17}"
