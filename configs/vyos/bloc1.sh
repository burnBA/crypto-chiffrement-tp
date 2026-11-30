#!/bin/vbash
# Bloc 1 : zone DNS lab.local (TP6) et serveur DHCP du lab (TP7) sur rtr-lab.
# Usage : ssh rtr-lab 'vbash -s' < configs/vyos/bloc1.sh
source /opt/vyatta/etc/functions/script-template
configure
set service dns forwarding authoritative-domain lab.local records a rtr address 10.10.10.1
set service dns forwarding authoritative-domain lab.local records a srv address 10.10.10.10
set service dns forwarding authoritative-domain lab.local records a mail address 10.10.10.10
set service dns forwarding authoritative-domain lab.local records a cli address 10.10.10.20
set service dns forwarding authoritative-domain lab.local records a kali address 10.10.10.100
set service dns forwarding authoritative-domain lab.local records mx @ server mail.lab.local
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 subnet-id 1
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 option default-router 10.10.10.1
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 option name-server 10.10.10.1
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 option domain-name lab.local
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 lease 3600
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 range 0 start 10.10.10.150
set service dhcp-server shared-network-name LAB subnet 10.10.10.0/24 range 0 stop 10.10.10.199
commit
save
exit
