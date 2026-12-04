---
title: IPsec / IKEv2 — comprendre puis durcir un VPN site à site
type: slide
slideOptions:
  theme: white
  transition: slide
---

# IPsec / IKEv2
### Comprendre puis durcir un VPN site à site

Lab Crypto & Chiffrement, décembre 2026
*rtr-lab (VyOS) ⇄ srv-app (Ubuntu, strongSwan)*

---

## Au programme

1. À quoi sert IPsec
2. Les briques : IKE, ESP, SA
3. IKEv2 en quatre échanges
4. Diffie-Hellman et PFS
5. Notre tunnel **avant**
6. Le durcissement **après**
7. Les preuves en captures
8. Démo live

---

## IPsec, c'est quoi ?

- Une suite de protocoles qui protège **la couche réseau (IP)**
- Tout ce qui passe dans le tunnel est protégé : ping, HTTP, SMB, DNS… **quelle que soit l'appli**
- Usage typique : relier **deux sites** (VPN site à site) ou un poste nomade au SI

| | TLS | IPsec |
|---|---|---|
| Couche | transport / appli | réseau |
| Protège | une connexion | tout un réseau |
| Configuré par | l'appli | le système / le routeur |

---

## Les trois briques

- **IKE** (*Internet Key Exchange*, UDP 500 / 4500)
  négocie les algorithmes, authentifie les deux passerelles, fabrique les clés
- **ESP** (*Encapsulating Security Payload*, protocole IP 50)
  chiffre et authentifie les paquets de données
- ~~AH~~ (*Authentication Header*) : intégrité sans chiffrement, quasi abandonné

> IKE est le **plan de contrôle**, ESP le **plan de données**.

---

## Mode tunnel

Le paquet d'origine **entier** est chiffré puis encapsulé dans un nouveau paquet IP.

```
Paquet d'origine :           [ IP 10.50.2.1 → 10.50.1.1 | ICMP | données ]

Sur le réseau (mode tunnel) :
[ IP 10.10.10.10 → 10.10.10.1 | ESP SPI, n° seq | ░░░ chiffré ░░░ | ICV ]
                                                 └ paquet d'origine ┘
```

Un observateur voit **les deux passerelles**, pas les adresses internes ni le protocole transporté.

---

## SA, SPI, SAD

- **SA** (*Security Association*) : un contrat à sens unique
  *algorithmes + clés + durée de vie*
- Un tunnel = **une IKE SA** + **deux SA ESP** (une par sens)
- Le **SPI** (32 bits, en clair dans chaque paquet ESP) dit au récepteur quelle SA utiliser
- Sous Linux, les SA sont dans le noyau (base *xfrm*) :

```
$ ip xfrm state
src 10.10.10.10 dst 10.10.10.1
    proto esp spi 0xc8352832 reqid 1 mode tunnel
    aead rfc4106(gcm(aes)) 0x…(256 bits de clé + 32 bits de sel) 128
```

---

## IKEv2 en quatre échanges

| Échange | Contenu | Visible ? |
|---|---|---|
| **IKE_SA_INIT** | propositions d'algorithmes, clé publique DH, nonces | **en clair** |
| **IKE_AUTH** | identités, preuve PSK ou certificat, 1re SA ESP | chiffré |
| **CREATE_CHILD_SA** | renouvellement d'une SA (nouveau DH si PFS) | chiffré |
| **INFORMATIONAL** | suppression de SA, erreurs, DPD | chiffré |

Si aucune proposition ne convient : **NO_PROPOSAL_CHOSEN**, pas de tunnel.

---

## Une suite cryptographique

Chaque proposition IKE combine quatre transformations :

| Rôle | Avant | Après |
|---|---|---|
| Chiffrement (ENCR) | AES-256-CBC | **AES-256-GCM** (ICV 16 o) |
| Intégrité (INTEG) | HMAC-SHA-256-128 | *incluse dans GCM* |
| Dérivation (PRF) | HMAC-SHA-256 | **HMAC-SHA-384** |
| Échange de clé (KE) | MODP 2048 (groupe 14) | **ECP-384 (groupe 20)** |

GCM est un chiffrement **AEAD** : chiffre et authentifie en une seule passe.

---

## Diffie-Hellman et PFS

- Diffie-Hellman : les deux passerelles se mettent d'accord sur un secret **sans jamais l'envoyer**
- **PFS** (*Perfect Forward Secrecy*) : à chaque renouvellement de SA, **un nouveau DH**
  → les nouvelles clés ne se déduisent pas des anciennes
  → voler une clé ne déchiffre qu'**une** période (1 h ici), pas tout l'historique
- Détail IKEv2 : la **première** SA ESP est dérivée du DH d'IKE ; la PFS s'applique aux **renouvellements** (CREATE_CHILD_SA)

---

## Notre lab

```
 site A 10.50.1.0/24                                       site B 10.50.2.0/24
 dum0 10.50.1.1 ── rtr-lab 10.10.10.1 ══ IPsec ══ srv-app 10.10.10.10 ── siteb 10.50.2.1
                   VyOS (strongSwan 6)              Ubuntu (strongSwan 5.9, swanctl)
```

- Authentification par **clé pré-partagée** (PSK), identités = adresses IP
- Captures prises **sur srv-app** (`tcpdump`), analysées dans Wireshark sur Kali
- Pour le TP, on déchiffre ESP avec les clés lues dans `ip xfrm state` (**lab uniquement**)

---

## Avant : la config du TP16

```
# srv-app : /etc/swanctl/conf.d/tp16-lab.conf
version       = 2
proposals     = aes256-sha256-modp2048
esp_proposals = aes256-sha256-modp2048
```

```
# rtr-lab : VyOS
set vpn ipsec ike-group IKE-LAB proposal 1 encryption aes256
set vpn ipsec ike-group IKE-LAB proposal 1 hash sha256
set vpn ipsec ike-group IKE-LAB proposal 1 dh-group 14
set vpn ipsec esp-group ESP-LAB pfs dh-group14
```

Correct, mais perfectible.

---

## Pourquoi durcir ?

- **IKEv1** : protocole de 1998, officiellement déprécié (**RFC 9395**, 2023) ; son *Aggressive Mode* expose un hash de la PSK attaquable hors ligne
- **MODP 2048** : ≈ 112 bits de sécurité, gros messages (clé publique de 256 octets)
- **ECP-384** : ≈ 192 bits de sécurité avec une clé publique de 96 octets
- **AES-GCM** : AEAD, une seule clé et une seule passe, accéléré matériellement (AES-NI)
- **PRF SHA-384** : cohérent avec le niveau de sécurité d'ECP-384

---

## Après : la config durcie

```
# srv-app
version       = 2                          # IKEv2 seulement
proposals     = aes256gcm16-prfsha384-ecp384
esp_proposals = aes256gcm16-ecp384          # PFS : DH 20 à chaque rekey
```

```
# rtr-lab (VyOS)
set vpn ipsec ike-group IKE-LAB key-exchange ikev2
set vpn ipsec ike-group IKE-LAB proposal 1 encryption aes256gcm128
set vpn ipsec ike-group IKE-LAB proposal 1 hash sha384
set vpn ipsec ike-group IKE-LAB proposal 1 prf prfsha384
set vpn ipsec ike-group IKE-LAB proposal 1 dh-group 20
set vpn ipsec esp-group ESP-LAB pfs dh-group20
set vpn ipsec esp-group ESP-LAB proposal 1 encryption aes256gcm128
```

Snapshots Proxmox pris avant : `avant-ipsec-durci` (VM 502 et 504).

---

## Avant / après en un tableau

| | Avant | Après |
|---|---|---|
| IKE SA | `AES_CBC-256/HMAC_SHA2_256_128/PRF_HMAC_SHA2_256/MODP_2048` | `AES_GCM_16-256/PRF_HMAC_SHA2_384/ECP_384` |
| SA ESP après rekey | `AES_CBC-256/HMAC_SHA2_256_128/MODP_2048` | `AES_GCM_16-256/ECP_384` |
| IKE_SA_INIT (requête) | 506 octets | **338 octets** |
| Paquet ESP (ping 64 o) | 170 octets | **154 octets** |
| IKEv1 | refusé | refusé |
| Ancienne suite CBC/MODP 2048 | acceptée | **refusée** |

---

## Capture : IKE_SA_INIT avant

![IKE_SA_INIT avant : AES-CBC, HMAC-SHA-256, PRF SHA-256, MODP 2048](../captures/TP16-durci/TP16_etape1_avant-ike-sa-init-proposition.png)

Quatre transformations, dont l'intégrité séparée et le groupe **MODP 2048 (14)**.

---

## Capture : IKE_SA_INIT après

![IKE_SA_INIT après : AES-GCM 16, PRF SHA-384, ECP 384](../captures/TP16-durci/TP16_etape4_apres-ike-sa-init-proposition.png)

Trois transformations : **AES-GCM with a 16 octet ICV**, **PRF_HMAC_SHA2_384**, **384-bit random ECP group (20)**.

---

## Capture : ESP déchiffré avant

![ESP avant : IV 16 octets, ICV HMAC-SHA-256-128](../captures/TP16-durci/TP16_etape2_avant-esp-dechiffre.png)

AES-CBC : IV de 16 octets, ICV **HMAC-SHA-256-128**, bourrage jusqu'au bloc de 16.

----

## Capture : ESP déchiffré après

![ESP après : IV 8 octets, ICV AES-GCM RFC 4106](../captures/TP16-durci/TP16_etape5_apres-esp-dechiffre.png)

AES-GCM : IV de 8 octets, ICV **AES-GCM [RFC4106]**, presque pas de bourrage. Le motif `IPSEC-APRES-2026` (hex `4950534543…`) se lit dans les données ICMP.

---

## Preuve 1 : IKEv1 refusé

![Tentative IKEv1 Main Mode : réponse Informational NO-PROPOSAL-CHOSEN](../captures/TP16-durci/TP16_etape6_apres-tentative-ikev1-refusee-no-proposal-chosen.png)

srv-app tente un **Main Mode IKEv1** avec la **bonne PSK** : rtr-lab répond `NO-PROPOSAL-CHOSEN` (journal : *no IKE config found*).

---

## Preuve 2 : l'ancienne suite est refusée

![IKEv2 avec AES-CBC / MODP 2048 : NO_PROPOSAL_CHOSEN](../captures/TP16-durci/TP16_etape7_apres-ancienne-suite-cbc-modp2048-refusee.png)

Même IKEv2, mais avec l'ancienne proposition : refus dès **IKE_SA_INIT**. Pas de repli possible vers des algorithmes plus faibles.

---

## Preuve 3 : la PFS au renouvellement

```
# swanctl --rekey --child site-b-vers-site-a ; swanctl --list-sas
site-b-vers-site-a: #92, DELETED,   ESP:AES_GCM_16-256
    in  c64f2fef   out ca07e912
site-b-vers-site-a: #93, INSTALLED, ESP:AES_GCM_16-256/ECP_384
    in  c96e1867   out c8352832
```

- Nouvelle SA = **nouveaux SPI** et **nouvelles clés**
- `/ECP_384` : un échange Diffie-Hellman neuf a eu lieu (avant : `/MODP_2048`)
- La SA initiale n'affiche pas de groupe : ses clés viennent du DH d'IKE

---

## Limites et pistes

- La **PSK** reste le maillon faible : passer à des **certificats** (PKI du TP27)
- Post-quantique : strongSwan 6 et VyOS proposent déjà **ML-KEM** (groupes 33 à 35) en échange de clé additionnel (RFC 9370)
- Clés lisibles par root sur une passerelle : c'est ce qui nous permet de déchiffrer en TP, **à protéger en vrai**
- WireGuard (TP17) : même objectif, configuration bien plus simple, mais suite crypto figée

---

## Démo live

Sur srv-app puis rtr-lab, en direct :

1. La config : `version = 2`, suites GCM / SHA-384 / ECP-384
2. `swanctl --list-sas` : le tunnel négocié, ses SPI
3. Un ping site B → site A : les compteurs ESP montent
4. `swanctl --rekey` : nouveaux SPI, `/ECP_384` = PFS
5. Tentative **IKEv1** → `NO_PROPOSAL_CHOSEN`
6. Tentative avec l'**ancienne suite** → `NO_PROPOSAL_CHOSEN`
7. Le même tunnel vu du routeur VyOS : `show vpn ipsec sa`

---

## À retenir

- IPsec protège **tout le trafic IP** entre deux réseaux
- **IKE** négocie et fabrique les clés, **ESP** protège les données
- Une config sûre : **IKEv2 seul**, **AEAD (AES-GCM)**, **DH elliptique ≥ 19**, **PFS**
- Les deux côtés doivent proposer la même suite, sinon **NO_PROPOSAL_CHOSEN** : c'est aussi ce qui empêche le repli vers des algorithmes faibles

Fichiers : [`docs/ipsec-demo/manip-live.md`](../docs/ipsec-demo/manip-live.md), [`pcap/TP16-durci/`](../pcap/TP16-durci/), [`scripts/demo-ipsec.ps1`](../scripts/demo-ipsec.ps1), [`configs/vyos/ipsec-durci.sh`](../configs/vyos/ipsec-durci.sh), [`configs/srv-app/ipsec-demo.sh`](../configs/srv-app/ipsec-demo.sh)
