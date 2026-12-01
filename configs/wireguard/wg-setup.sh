#!/usr/bin/env bash
# TP17 : tunnel WireGuard srv-app (10.99.0.1) <-> kali-tp (10.99.0.2), UDP 51820.
# Les clés privées sont générées sur chaque machine et ne quittent jamais /etc/wireguard.
# Lancement depuis le PC (Git Bash) :  bash configs/wireguard/wg-setup.sh
set -euo pipefail

genkey='umask 077; [ -f /etc/wireguard/priv ] || wg genkey > /etc/wireguard/priv; wg pubkey < /etc/wireguard/priv'
PUB_SRV=$(ssh srv-app "sudo bash -c '$genkey'")
PUB_KALI=$(ssh kali-tp "sudo bash -c '$genkey'")
echo "srv-app : $PUB_SRV"
echo "kali-tp : $PUB_KALI"

# srv-app : « serveur », écoute sur 51820 ; PostUp lit la clé privée dans le fichier
ssh srv-app "sudo tee /etc/wireguard/wg0.conf >/dev/null" <<C
[Interface]
Address = 10.99.0.1/24
ListenPort = 51820
PostUp = wg set %i private-key /etc/wireguard/priv

[Peer]
# kali-tp
PublicKey = $PUB_KALI
AllowedIPs = 10.99.0.2/32
C

# kali-tp : « client », c'est lui qui initie le handshake
ssh kali-tp "sudo tee /etc/wireguard/wg0.conf >/dev/null" <<C
[Interface]
Address = 10.99.0.2/24
PostUp = wg set %i private-key /etc/wireguard/priv

[Peer]
# srv-app
PublicKey = $PUB_SRV
Endpoint = 10.10.10.10:51820
AllowedIPs = 10.99.0.0/24
C

ssh srv-app 'sudo chmod 600 /etc/wireguard/wg0.conf; sudo systemctl enable --now wg-quick@wg0; sudo wg show wg0 | grep -v private'
ssh kali-tp 'sudo chmod 600 /etc/wireguard/wg0.conf'
