#!/bin/vbash
# TP16 : VPN IPsec site à site (IKEv2, PSK) entre rtr-lab (site A 10.50.1.0/24) et srv-app (site B 10.50.2.0/24).
# Les deux « sites » sont simulés par des interfaces dummy ; les extrémités du tunnel sont 10.10.10.1 et 10.10.10.10.
# ESP en AES-256-CBC + HMAC-SHA-256 (et pas AES-GCM) pour que Wireshark puisse déchiffrer avec les clés du lab.
# Usage : ssh rtr-lab 'vbash -s' < configs/vyos/bloc3-ipsec.sh
source /opt/vyatta/etc/functions/script-template
configure
set interfaces dummy dum0 address 10.50.1.1/24
set interfaces dummy dum0 description 'TP16 site A'
set vpn ipsec interface eth1
set vpn ipsec ike-group IKE-LAB key-exchange ikev2
set vpn ipsec ike-group IKE-LAB lifetime 28800
set vpn ipsec ike-group IKE-LAB proposal 1 dh-group 14
set vpn ipsec ike-group IKE-LAB proposal 1 encryption aes256
set vpn ipsec ike-group IKE-LAB proposal 1 hash sha256
set vpn ipsec esp-group ESP-LAB mode tunnel
set vpn ipsec esp-group ESP-LAB lifetime 3600
set vpn ipsec esp-group ESP-LAB pfs dh-group14
set vpn ipsec esp-group ESP-LAB proposal 1 encryption aes256
set vpn ipsec esp-group ESP-LAB proposal 1 hash sha256
set vpn ipsec authentication psk LAB id 10.10.10.1
set vpn ipsec authentication psk LAB id 10.10.10.10
set vpn ipsec authentication psk LAB secret 'LabCrypto-IPsec-2026'
set vpn ipsec site-to-site peer srv-app authentication mode pre-shared-secret
set vpn ipsec site-to-site peer srv-app authentication local-id 10.10.10.1
set vpn ipsec site-to-site peer srv-app authentication remote-id 10.10.10.10
set vpn ipsec site-to-site peer srv-app connection-type initiate
set vpn ipsec site-to-site peer srv-app ike-group IKE-LAB
set vpn ipsec site-to-site peer srv-app default-esp-group ESP-LAB
set vpn ipsec site-to-site peer srv-app local-address 10.10.10.1
set vpn ipsec site-to-site peer srv-app remote-address 10.10.10.10
set vpn ipsec site-to-site peer srv-app tunnel 1 local prefix 10.50.1.0/24
set vpn ipsec site-to-site peer srv-app tunnel 1 remote prefix 10.50.2.0/24
commit
save
exit
