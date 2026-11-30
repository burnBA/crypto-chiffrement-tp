#!/bin/vbash
# rtr-lab (VM 504) : passerelle 10.10.10.1, NAT vers le LAN, pare-feu, relais DNS.
# Applique en script (un long collage interactif se melange dans le terminal VyOS).
# Usage : ssh -J jarvis vyos@10.10.10.1 'vbash -s' < rtr-lab.sh
source /opt/vyatta/etc/functions/script-template
configure
set system host-name rtr-lab
set system time-zone Europe/Zurich
set system name-server 192.168.1.1
set interfaces ethernet eth0 description 'WAN LAN maison (vmbr0)'
set interfaces ethernet eth0 address dhcp
set interfaces ethernet eth1 description 'LAB 10.10.10.0/24 (vmbr2)'
set interfaces ethernet eth1 address 10.10.10.1/24
set system login user vyos authentication public-keys tp-ensa-bruno type ssh-ed25519
set system login user vyos authentication public-keys tp-ensa-bruno key AAAAC3NzaC1lZDI1NTE5AAAAIFAtgKa+NUj0KMpk1MW0v4wbsZfKbvEfkghNvXDFc/Vq
set service ssh listen-address 10.10.10.1
set service dns forwarding listen-address 10.10.10.1
set service dns forwarding allow-from 10.10.10.0/24
set service dns forwarding name-server 192.168.1.1
set nat source rule 100 description 'Lab -> LAN/Internet'
set nat source rule 100 outbound-interface name eth0
set nat source rule 100 source address 10.10.10.0/24
set nat source rule 100 translation address masquerade
set firewall global-options state-policy established action accept
set firewall global-options state-policy related action accept
set firewall global-options state-policy invalid action drop
set firewall ipv4 forward filter default-action drop
set firewall ipv4 forward filter rule 5 description 'Lab ne parle pas aux machines du LAN maison'
set firewall ipv4 forward filter rule 5 action drop
set firewall ipv4 forward filter rule 5 inbound-interface name eth1
set firewall ipv4 forward filter rule 5 destination address 192.168.0.0/16
set firewall ipv4 forward filter rule 10 description 'Lab -> Internet (mises a jour)'
set firewall ipv4 forward filter rule 10 action accept
set firewall ipv4 forward filter rule 10 inbound-interface name eth1
set firewall ipv4 forward filter rule 10 source address 10.10.10.0/24
set firewall ipv4 input filter default-action drop
set firewall ipv4 input filter rule 10 description 'Lab -> routeur (SSH, DNS, ping)'
set firewall ipv4 input filter rule 10 action accept
set firewall ipv4 input filter rule 10 inbound-interface name eth1
set firewall ipv4 input filter rule 20 description 'Reponses DHCP sur le WAN'
set firewall ipv4 input filter rule 20 action accept
set firewall ipv4 input filter rule 20 inbound-interface name eth0
set firewall ipv4 input filter rule 20 protocol udp
set firewall ipv4 input filter rule 20 source port 67
set firewall ipv4 input filter rule 20 destination port 68
set firewall ipv4 input filter rule 30 action accept
set firewall ipv4 input filter rule 30 inbound-interface name lo
commit
save
exit
