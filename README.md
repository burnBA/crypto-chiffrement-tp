# crypto-chiffrement-tp

Travaux pratiques « Crypto et Chiffrement » (TP0 à TP31), réalisés sur un home lab Proxmox.

## Lab

Réseau isolé `10.10.10.0/24` sur le bridge `vmbr2` (sans uplink), passerelle/pare-feu VyOS.

| ID  | Nom      | OS           | IP           | Rôle |
|-----|----------|--------------|--------------|------|
| 504 | rtr-lab  | VyOS rolling | 10.10.10.1   | Passerelle, NAT, pare-feu, IPsec |
| 502 | srv-app  | Ubuntu 24.04 | 10.10.10.10  | Services (Nginx/PKI, FTP, SSH, mail, VPN) |
| 503 | cli-test | Debian 13    | 10.10.10.20  | Client |
| 501 | kali-tp  | Kali 2026.3  | 10.10.10.100 | Capture, analyse |
| —   | jarvis   | Proxmox VE   | 10.10.10.254 | Accès d'administration uniquement (pas de routage) |

## Arborescence

- `scripts/capture.sh` : capture d'écran nommée `TPxx_etapeN_description.png` dans `captures/TPxx/`
- `scripts/hackmd-push.py` : publie `rapports/TPxx.md` sur HackMD (token dans `HACKMD_TOKEN`)
- `scripts/tp-lib.sh` : fonctions communes sur Kali (`cap_start`/`cap_stop`, `shot` = capture d'écran Wireshark avec filtre)
- `scripts/bloc2-trafic.sh` : génère et capture le trafic des TP8 à TP11 (HTTP, FTP/SFTP, Telnet/SSH, SMTP/POP3/IMAP)
- `configs/srv-app/bloc2-setup.sh` : services en clair du bloc 2 sur srv-app (Flask, vsftpd, telnetd, Postfix, Dovecot)
- `docs/bloc0/` : journal du montage du lab
- `captures/`, `rapports/`, `pcap/` : livrables par TP (`TPxx_Sujet_Date.pcapng`)
