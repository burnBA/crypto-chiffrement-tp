# Crypto et Chiffrement : sommaire des TP (TP0 à TP31)

*Bruno Alves, home lab Proxmox isolé `10.10.10.0/24` (VyOS rtr-lab, srv-app Ubuntu, cli-test Debian, kali-tp). TP réalisés du 30/11 au 04/12/2026.*

Chaque TP a un **rapport sur GitHub** (dépôt [burnBA/crypto-chiffrement-tp](https://github.com/burnBA/crypto-chiffrement-tp), avec captures d'écran, pcap, scripts et configurations) et sa **note HackMD**.

[TOC]

## Présentations et projet final

| Document | HackMD | GitHub |
|---|---|---|
| **Présentation IPsec / IKEv2** : comprendre puis durcir un VPN site à site (démo sur le tunnel du TP16) | [note](https://hackmd.io/DSyKskO7TgiLMFLk8RjhBw) · [mode slides](https://hackmd.io/p/DSyKskO7TgiLMFLk8RjhBw) | [TP16-DEMO.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/claude/project-thread-o7mdxq/rapports/TP16-DEMO.md) |
| **Rapport TP31** : projet final, messagerie chiffrée de bout en bout (TLS 1.3, TLS mutuel, CRL) | [note](https://hackmd.io/FgE3JvBwQ-2m_yZula1t6A) | [TP31.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP31.md) · [plan de la présentation](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/docs/bloc6/TP31_presentation.md) |

## Bloc 0 : montage du lab

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| Lab | Montage du lab : bridge isolé `vmbr2`, VM VyOS, srv-app, cli-test, Kali | | [journal du montage](https://github.com/burnBA/crypto-chiffrement-tp/tree/main/docs/bloc0) |
| TP00 | Environnement Kali et Wireshark : interface de capture, droits `dumpcap`, filtre d'administration | [note](https://hackmd.io/I0rscSJUTGuyoP3k9mte-g) | [TP00.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP00.md) |

## Bloc 1 : fondamentaux réseau

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| TP01 | Premiers pas Wireshark : capture, filtres, ARP, ICMP et HTTP par nom | [note](https://hackmd.io/I7nlQsIuS5mEtYC45GgpZA) | [TP01.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP01.md) |
| TP02 | Ethernet et ARP : table ARP, requête broadcast et réponse unicast | [note](https://hackmd.io/OhRDsuJERN2Xoj9pBexioA) | [TP02.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP02.md) |
| TP03 | IPv4 et ICMP : en-tête IP, MTU et fragmentation | [note](https://hackmd.io/a76MJCaTQvOYqbS_SxWH3g) | [TP03.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP03.md) |
| TP04 | Routage et TTL : traceroute et messages ICMP Time Exceeded | [note](https://hackmd.io/5frRxmS4SF2K1h1ZPhaiuw) | [TP04.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP04.md) |
| TP05 | TCP : poignée de main, numéros de séquence et fermeture | [note](https://hackmd.io/UbrK6USPSHevigpUd--KoA) | [TP05.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP05.md) |
| TP06 | UDP et DNS : zone `lab.local` sur VyOS, types d'enregistrements | [note](https://hackmd.io/2qc7NMDdR9uR_UPtweIjZQ) | [TP06.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP06.md) |
| TP07 | DHCP : échange DORA avec le serveur Kea de VyOS | [note](https://hackmd.io/CMBE8A9GRP2dv2L2pcZXOw) | [TP07.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP07.md) |

## Bloc 2 : protocoles en clair

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| TP08 | HTTP en clair : identifiants lus dans un POST et en HTTP Basic | [note](https://hackmd.io/us83wW_PTEyXoFCml0fO4Q) | [TP08.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP08.md) |
| TP09 | FTP contre SFTP : mot de passe et fichiers lisibles, puis chiffrés | [note](https://hackmd.io/15RJ6q7ZT4aYRp2CjZfedA) | [TP09.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP09.md) |
| TP10 | Telnet contre SSH : frappe par frappe en clair, puis session chiffrée | [note](https://hackmd.io/O2Xm40FITJ6K3FGrejMNag) | [TP10.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP10.md) |
| TP11 | Messagerie : SMTP, POP3 et IMAP sans TLS (Postfix, Dovecot) | [note](https://hackmd.io/N4c6jI-JTvCdH9cFMOeVIQ) | [TP11.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP11.md) |

## Bloc 3 : TLS, SSH et VPN

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| TP12 | Anatomie d'un handshake TLS : PKI du lab, Nginx HTTPS, ClientHello et ServerHello | [note](https://hackmd.io/9pmnnylWSCO1X1wOiLWrmw) | [TP12.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP12.md) |
| TP13 | Déchiffrer du TLS 1.3 dans Wireshark avec `SSLKEYLOGFILE` | [note](https://hackmd.io/fVtvGLEUTWevTw1ODn1cmQ) | [TP13.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP13.md) |
| TP14 | Forward Secrecy : RSA statique déchiffrable avec la clé privée, ECDHE non | [note](https://hackmd.io/SLVQXEVfQ6yuJc_esZuqww) | [TP14.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP14.md) |
| TP15 | SSH : clés d'hôte, empreinte et authentification par clé Ed25519 | [note](https://hackmd.io/JOeOaKIQRAu1eiizAOAB-w) | [TP15.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP15.md) |
| TP16 | IPsec et ESP : VPN site à site IKEv2 entre VyOS et strongSwan | [note](https://hackmd.io/B5WhP3jCSB2MbSfOOvn13g) | [TP16.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP16.md) |
| TP17 | WireGuard : tunnel srv-app ↔ Kali, handshake Noise et trafic chiffré | [note](https://hackmd.io/Et80XNrcRQSgWqnlMM4mBQ) | [TP17.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP17.md) |

## Bloc 4 : Wi-Fi (banc simulé `mac80211_hwsim`)

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| TP18 | Capture du 4-way handshake WPA2 (EAPOL) | [note](https://hackmd.io/AjiYRmgIRwqtoUU_g2-hfw) | [TP18.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP18.md) |
| TP19 | Attaque par dictionnaire WPA2 (aircrack-ng) et déchiffrement du trafic | [note](https://hackmd.io/CrWouO9tSzW0YMYoOpvH_Q) | [TP19.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP19.md) |
| TP20 | WPA3-SAE : échange Commit/Confirm, l'attaque par dictionnaire hors ligne échoue | [note](https://hackmd.io/Ki1qpjh4SqO3QpsOU5KSbQ) | [TP20.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP20.md) |

## Bloc 5 : cryptographie appliquée

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| TP21 | Fonctions de hachage : effet avalanche et collision MD5 | [note](https://hackmd.io/wipaY4cORGCQb1e0X53h3Q) | [TP21.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP21.md) |
| TP22 | Craquage de mots de passe : hashcat sur MD5/SHA-256 contre Argon2id | [note](https://hackmd.io/vQlv-xUlT_ak0ArN0kisNg) | [TP22.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP22.md) |
| TP23 | AES : motif visible en ECB, CBC et GCM (authenticité) | [note](https://hackmd.io/w9eBykd2SoGPUvUU3MIvKA) | [TP23.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP23.md) |
| TP24 | RSA et ECC : chiffrement OAEP, signatures, tailles RSA-3072 contre Ed25519 | [note](https://hackmd.io/NvQBj7E9QE2JvjM7jrniMA) | [TP24.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP24.md) |
| TP25 | Diffie-Hellman à la main et attaque de l'intermédiaire (MITM) | [note](https://hackmd.io/bsmdWWbQS2eiEIqmKm0OpA) | [TP25.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP25.md) |
| TP26 | PGP et GPG : chiffrer, signer, déchiffrer et vérifier entre deux trousseaux | [note](https://hackmd.io/vxjUApCBTUGPN_KvbZzVcQ) | [TP26.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP26.md) |
| TP27 | PKI : CA racine, CA intermédiaire, vérification de chaîne, révocation et CRL | [note](https://hackmd.io/BHvQFoKcRtamHFR8EQmBmA) | [TP27.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP27.md) |
| TP28 | Chiffrement de disque LUKS2 sur un conteneur fichier | [note](https://hackmd.io/08UwvQPCSmmXfdZLh2cy0A) | [TP28.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP28.md) |
| TP29 | Cryptanalyse RSA : factorisation de Fermat et petit exposant | [note](https://hackmd.io/J2l4zbQNQC2D7U-PWuyTvg) | [TP29.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP29.md) |
| TP30 | Post-quantique : ML-KEM, ML-DSA et handshake TLS 1.3 hybride X25519MLKEM768 | [note](https://hackmd.io/AUnS5xroRMC0Zb0xLFYkFA) | [TP30.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP30.md) |

## Bloc 6 : projet final

| TP | Sujet | HackMD | GitHub |
|---|---|---|---|
| TP31 | Messagerie chiffrée de bout en bout : Nginx TLS 1.3 seul, TLS mutuel, CRL, capture chiffrée puis déchiffrée | [note](https://hackmd.io/FgE3JvBwQ-2m_yZula1t6A) | [TP31.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/main/rapports/TP31.md) |
| Démo | IPsec durci sur le tunnel du TP16 (présentation en slides) | [mode slides](https://hackmd.io/p/DSyKskO7TgiLMFLk8RjhBw) | [TP16-DEMO.md](https://github.com/burnBA/crypto-chiffrement-tp/blob/claude/project-thread-o7mdxq/rapports/TP16-DEMO.md) |
