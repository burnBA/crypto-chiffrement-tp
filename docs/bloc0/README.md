# Bloc 0 : montage du lab (30/11/2026)

## Réseau isolé

- Bridge Proxmox `vmbr2`, **sans port physique** (`bridge-ports none`) : aucun lien direct avec le LAN.
- Réseau `10.10.10.0/24`. L'hôte Proxmox a `10.10.10.254` pour l'administration uniquement, et `net.ipv4.ip_forward = 0` : il ne route pas.
- Seule sortie : le routeur VyOS `rtr-lab` (eth0 sur le LAN en DHCP, eth1 = 10.10.10.1), qui fait :
  - NAT (masquerade) du lab vers Internet, pour les mises à jour ;
  - pare-feu `forward` par défaut en drop : le lab peut sortir vers Internet, mais **pas vers les machines du LAN maison** (192.168.0.0/16), et rien n'entre depuis le LAN (seul le trafic de retour, en état established/related, passe) ;
  - pare-feu `input` par défaut en drop : le routeur n'accepte que le lab (SSH, DNS, ping) et les réponses DHCP du WAN ;
  - relais DNS sur 10.10.10.1.
- Config : [`configs/vyos/rtr-lab.sh`](../../configs/vyos/rtr-lab.sh).

Vérifications (`07_vyos.txt`, `08_demarrage.txt`) : depuis cli-test, le ping vers 1.1.1.1 répond et la résolution DNS marche, mais le ping vers 192.168.1.42 (LAN) échoue.

## Machines

| ID  | Nom      | OS               | IP           | vCPU / RAM / disque | Notes |
|-----|----------|------------------|--------------|---------------------|-------|
| 504 | rtr-lab  | VyOS 2026.11 rolling | 10.10.10.1 | 1 / 1 Go / 8 Go | eth0 vmbr0 (DHCP), eth1 vmbr2 |
| 502 | srv-app  | Ubuntu 24.04 (cloud-init) | 10.10.10.10 | 2 / 3 Go / 24 Go | utilisateur `tp`, clé SSH |
| 503 | cli-test | Debian 13 (CT non privilégié) | 10.10.10.20 | 1 / 1 Go / 8 Go | root, clé SSH |
| 501 | kali-tp  | Kali 2026.3 (image QEMU officielle, SHA256 vérifié) | 10.10.10.100 | 4 / 4 Go / 80 Go thin | snapshot `base-propre` |

RAM totale du lab : 9 Go (le lab du TP ENSA n'est pas lancé en même temps).

Accès depuis le PC : `ssh rtr-lab | srv-app | cli-test | kali-tp` (alias passant par `jarvis`).

## Outils sur Kali

- `capture.sh tp <n>` puis `capture.sh [-w|-s] "description"` produit `captures/TPxx/TPxx_etapeN_description.png`.
- `hackmd-push.py push TPxx` publie `rapports/TPxx.md` ; le token est dans `~/.config/hackmd/env` (chmod 600, jamais dans le dépôt).
