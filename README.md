# crypto-chiffrement-tp

Travaux pratiques « Crypto et Chiffrement » (TP0 à TP31), réalisés sur un home lab Proxmox.

**Sommaire de tous les TP** (liens vers chaque rapport et chaque note HackMD, présentation IPsec, projet final TP31) : [rapports/SOMMAIRE.md](rapports/SOMMAIRE.md), aussi publié sur [HackMD](https://hackmd.io/FjvJmLBpSaOwfXdnnTm4Lw).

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
- `configs/srv-app/bloc3-setup.sh` : PKI du lab (CA + certificat `srv.lab.local`) et Nginx HTTPS (443, 8443 RSA, 9443 ECDHE)
- `configs/srv-app/bloc3-ipsec.sh` + `configs/vyos/bloc3-ipsec.sh` : VPN IPsec IKEv2 site à site srv-app ↔ rtr-lab (TP16)
- `configs/wireguard/wg-setup.sh` : tunnel WireGuard srv-app ↔ Kali (TP17), clés privées générées sur place
- `scripts/bloc3-trafic.sh`, `scripts/bloc3-shots.sh`, `scripts/bloc3-ipsec-capture.sh` : trafic, captures pcap et captures d'écran des TP12 à TP17
- `docs/bloc0/` : journal du montage du lab
- `configs/wifi/` : banc Wi-Fi 100 % logiciel du bloc 4 (`mac80211_hwsim`), AP `hostapd` WPA2 puis WPA3-SAE, client `wpa_supplicant`
- `scripts/bloc4-wifi.sh` : scénarios TP18 (handshake WPA2), TP19 (craquage + déchiffrement), TP20 (WPA3-SAE) ; `scripts/bloc4-shots.sh` : captures d'écran Wireshark
- `scripts/bloc5-*` : TP21 à TP30 en ligne de commande (OpenSSL 3.6, GnuPG, Python) — hachage et collision MD5, craquage hashcat vs Argon2id, AES ECB/CBC/GCM (motif ECB), RSA/ECC, Diffie-Hellman + MITM, PGP, PKI avec révocation/CRL, LUKS, cryptanalyse (Fermat), post-quantique ML-KEM/ML-DSA
- `scripts/bloc6-tp31-*` + `configs/srv-app/bloc6-tp31-setup.sh`, `tp31-api.py` : projet final TP31, messagerie Nginx TLS 1.3 seul + TLS mutuel + CRL (certificats de la PKI du TP27), client Python, capture chiffrée puis déchiffrée (`editcap --inject-secrets`) ; `docs/bloc6/TP31_presentation.md` : plan et texte de la présentation
- Démo IPsec durci (sur le tunnel du TP16) : `rapports/TP16-DEMO.md` (présentation HackMD en mode slides), `scripts/demo-ipsec.ps1` (démo live pas à pas depuis le PC), `configs/vyos/ipsec-{avant,durci}.sh` + `configs/srv-app/ipsec-demo.sh` (bascule des profils, tests IKEv1 / ancienne suite / rekey), `scripts/ipsec-demo-capture.sh`, `scripts/ipsec-demo-shots.sh`, `scripts/xfrm2esp_sa.py` (pcap, captures d'écran, clés ESP pour Wireshark), `docs/ipsec-demo/` (antisèche de la manip live, schémas SVG rendus en PNG avec Chromium headless) ; livrables dans `pcap/TP16-durci/` et `captures/TP16-durci/`
- `captures/`, `rapports/`, `pcap/` : livrables par TP (`TPxx_Sujet_Date.pcapng`)
