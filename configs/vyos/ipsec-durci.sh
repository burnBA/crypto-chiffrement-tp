#!/bin/vbash
# Démo IPsec : profil « après » (durci) du tunnel TP16 sur rtr-lab.
#   IKEv2 seul, IKE en AES-256-GCM + PRF SHA-384 + DH 20 (ECP-384),
#   ESP en AES-256-GCM (ICV 128 bits) avec PFS DH 20 à chaque renouvellement de SA.
# Usage : ssh rtr-lab 'vbash -s' < configs/vyos/ipsec-durci.sh   (retour : ipsec-avant.sh)
source /opt/vyatta/etc/functions/script-template
configure
set vpn ipsec ike-group IKE-LAB key-exchange ikev2
set vpn ipsec ike-group IKE-LAB proposal 1 encryption aes256gcm128
set vpn ipsec ike-group IKE-LAB proposal 1 hash sha384
set vpn ipsec ike-group IKE-LAB proposal 1 prf prfsha384
set vpn ipsec ike-group IKE-LAB proposal 1 dh-group 20
set vpn ipsec esp-group ESP-LAB pfs dh-group20
set vpn ipsec esp-group ESP-LAB proposal 1 encryption aes256gcm128
set vpn ipsec esp-group ESP-LAB proposal 1 hash sha384
commit
save
exit
