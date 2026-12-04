# Démo live IPsec : la manip à faire en direct (option C)

Durée : 5 minutes environ. Tout se tape dans **PowerShell sur le PC**, sur srv-app puis sur rtr-lab.
Le tunnel est déjà en profil **durci** (c'est l'état laissé après la préparation).

## Avant de passer (5 minutes avant)

- Lab démarré (rtr-lab 504 et srv-app 502), et le TP ENSA éteint (RAM).
- Vérification en une commande, depuis le dépôt :
  ```powershell
  .\scripts\demo-ipsec.ps1 -Etat
  ```
  Tu dois voir deux fois `AES_GCM_16-256/PRF_HMAC_SHA2_384/ECP_384`.
- Si rien ne s'affiche (tunnel tombé) : `ssh srv-app "sudo swanctl --initiate --child site-b-vers-site-a"` puis relancer la vérification.
- Police du terminal agrandie (Ctrl + molette), fenêtre en plein écran.

## Phrase d'accroche

> « Je vous ai montré les captures. Maintenant je vous montre le tunnel en vrai, sur les deux passerelles, et je vais essayer de le forcer à revenir à des algorithmes faibles. »

---

## Étape 1 : la config, côté srv-app

```powershell
ssh srv-app
```
```bash
grep -E "version|proposals" /etc/swanctl/conf.d/tp16-lab.conf
```

Ce que tu vois :
```
    version = 2
    proposals = aes256gcm16-prfsha384-ecp384
        esp_proposals = aes256gcm16-ecp384
```

**Ce que tu dis :**
- `version = 2` : cette passerelle ne parle **que IKEv2**.
- `proposals` = la suite pour **IKE** (le canal de négociation) : AES-256 en mode **GCM**, **PRF SHA-384** pour dériver les clés, **ECP-384** pour Diffie-Hellman (groupe 20, courbe elliptique).
- `esp_proposals` = la suite pour **ESP** (les données). Le `ecp384` à la fin, c'est la **PFS** : à chaque renouvellement des clés, on refait un Diffie-Hellman.

*(Ne fais pas `cat` du fichier entier : il contient la clé pré-partagée.)*

## Étape 2 : le tunnel est monté

```bash
sudo swanctl --list-sas 2>/dev/null
```

**Ce que tu dis, ligne par ligne :**
- `rtr-lab: #.., ESTABLISHED, IKEv2` : l'**IKE SA** est établie avec rtr-lab, en IKEv2.
- `AES_GCM_16-256/PRF_HMAC_SHA2_384/ECP_384` : la suite **réellement négociée**, celle qu'on a configurée.
- `site-b-vers-site-a: ... INSTALLED, TUNNEL, ESP:AES_GCM_16-256` : la **SA ESP**, celle qui chiffre les données, en mode tunnel.
- `in  c…` / `out c…` : les deux **SPI**, un par sens. Une SA IPsec est à sens unique, donc il en faut deux.
- `local 10.50.2.0/24` / `remote 10.50.1.0/24` : les deux réseaux reliés par le tunnel (les sélecteurs de trafic).

*(Le `2>/dev/null` masque juste des avertissements de modules strongSwan non installés.)*

## Étape 3 : du trafic passe dans le tunnel

```bash
ping -c 3 -I 10.50.2.1 10.50.1.1
sudo swanctl --list-sas 2>/dev/null | grep -E "in  |out "
```

**Ce que tu dis :**
- Je pingue le **site A depuis le site B** : 10.50.2.1 et 10.50.1.1 sont les adresses internes.
- Les **compteurs** de paquets et d'octets de la SA augmentent : le ping est passé **dans** ESP.
- Sur le réseau, un observateur ne voit que 10.10.10.10 ⇄ 10.10.10.1 en ESP : ni les adresses internes, ni le fait que c'est un ping (cf. capture des slides).

## Étape 4 : la PFS en direct

```bash
sudo swanctl --rekey --child site-b-vers-site-a 2>/dev/null
sudo swanctl --list-sas 2>/dev/null
```

**Ce que tu dis :**
- Je force le **renouvellement des clés** de l'ESP (normalement automatique, toutes les heures environ).
- L'ancienne SA passe en `DELETED`, la nouvelle est `INSTALLED` avec **de nouveaux SPI**.
- La nouvelle affiche `ESP:AES_GCM_16-256/ECP_384` : le `/ECP_384` prouve qu'**un nouveau Diffie-Hellman** a eu lieu. C'est ça, la PFS : si quelqu'un vole les clés d'aujourd'hui, il ne déchiffre pas celles de demain ni d'hier.
- La toute première SA n'affiche pas de groupe : ses clés viennent du Diffie-Hellman d'IKE.

## Étape 5 : on essaie de forcer IKEv1

```bash
sudo ipsec-demo ikev1
```

Ce que tu vois :
```
-> swanctl --initiate --ike demo-ikev1   (IKEv1, aes256-sha256-modp2048)
   [IKE] initiating Main Mode IKE_SA demo-ikev1[..] to 10.10.10.1
   [IKE] received NO_PROPOSAL_CHOSEN error notify
```

**Ce que tu dis :**
- `ipsec-demo` est un petit script à moi : il crée une connexion de test **en IKEv1**, avec **la bonne clé pré-partagée** et les bonnes identités, et la lance vers rtr-lab.
- rtr-lab répond **NO_PROPOSAL_CHOSEN** : il refuse IKEv1, même avec le bon secret.
- Pourquoi c'est important : IKEv1 date de 1998, il est **officiellement déprécié** (RFC 9395) et son *Aggressive Mode* laisse fuiter de quoi attaquer la clé pré-partagée hors ligne.

## Étape 6 : on essaie de revenir à l'ancienne suite

```bash
sudo ipsec-demo ancienne
```

**Ce que tu dis :**
- Cette fois c'est bien de l'**IKEv2**, mais avec l'**ancienne suite** du TP16 : AES-CBC, SHA-256, Diffie-Hellman MODP 2048.
- Refus immédiat, **NO_PROPOSAL_CHOSEN**, dès le premier message (IKE_SA_INIT).
- Donc un attaquant ou un équipement mal configuré **ne peut pas faire redescendre** le tunnel vers des algorithmes plus faibles : c'est la vraie preuve du durcissement.

```bash
exit
```

## Étape 7 (si tu as le temps) : l'autre bout du tunnel, sur le routeur VyOS

```powershell
ssh rtr-lab
```
```
show vpn ipsec sa
```

**Ce que tu dis :**
- Même tunnel vu depuis rtr-lab : **même suite** `AES_GCM_16_256/ECP_384`, durée de vie, compteurs.
- Après le rekey de l'étape 4, tu peux voir une ligne `down` (l'ancienne SA, en cours de suppression) et une ligne `up` (la nouvelle).
- Les deux passerelles ont négocié **la même chose** : c'est obligatoire en IPsec, sinon pas de tunnel.

```
exit
```

## Conclusion (une phrase)

> « Avec trois lignes de config de chaque côté, on passe à IKEv2 seul, AES-GCM et Diffie-Hellman elliptique avec PFS, et on a vu en direct que tout retour en arrière est refusé. »

## Si une question tombe

| Question | Réponse courte |
|---|---|
| Pourquoi GCM plutôt que CBC + HMAC ? | GCM chiffre **et** authentifie en une passe (AEAD), plus rapide (AES-NI), moins de risques d'erreur d'assemblage. |
| Pourquoi ECP-384 et pas MODP 2048 ? | ≈ 192 bits de sécurité au lieu de ≈ 112, avec une clé publique 3 fois plus petite (96 o au lieu de 256 o). |
| Pourquoi on voit les clés ESP ? | `ip xfrm state` en root sur la passerelle : c'est voulu pour le TP (déchiffrer dans Wireshark). En production, c'est l'accès root qu'il faut protéger. |
| La PSK, c'est bien ? | C'est le maillon faible restant : la suite logique, ce sont des **certificats** (notre PKI du TP27). |
| Et le post-quantique ? | strongSwan 6 et VyOS proposent déjà **ML-KEM** en échange de clé additionnel (RFC 9370). |
| Différence avec WireGuard ? | WireGuard (TP17) : config bien plus simple, mais suite crypto figée et pas de négociation. |

## Plan B

Si le lab ne répond pas : rester sur les slides « Preuve 1 / 2 / 3 », qui montrent exactement les mêmes résultats en capture.
