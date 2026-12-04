#!/bin/vbash
# Démo IPsec : profil « avant » = config d'origine du TP16 sur rtr-lab (voir bloc3-ipsec.sh).
#   IKEv2, AES-256-CBC + HMAC-SHA-256, DH 14 (MODP 2048) pour IKE et pour la PFS de l'ESP.
# Usage : ssh rtr-lab 'vbash -s' < configs/vyos/ipsec-avant.sh
source /opt/vyatta/etc/functions/script-template
configure
set vpn ipsec ike-group IKE-LAB key-exchange ikev2
set vpn ipsec ike-group IKE-LAB proposal 1 encryption aes256
set vpn ipsec ike-group IKE-LAB proposal 1 hash sha256
delete vpn ipsec ike-group IKE-LAB proposal 1 prf
set vpn ipsec ike-group IKE-LAB proposal 1 dh-group 14
set vpn ipsec esp-group ESP-LAB pfs dh-group14
set vpn ipsec esp-group ESP-LAB proposal 1 encryption aes256
set vpn ipsec esp-group ESP-LAB proposal 1 hash sha256
commit
save
exit
