# Démo live IPsec : l'antisèche pas à pas

Durée : environ 5 minutes. Tu n'as besoin que d'**une fenêtre PowerShell** sur ton PC.
Aucun mot de passe ne sera demandé : les connexions SSH passent par ta clé, et `sudo` ne demande rien sur srv-app.

## Repère : où tu es, d'après l'invite

Le début de la ligne (l'« invite ») te dit sur quelle machine tu tapes. Regarde-le avant chaque commande.

| Invite à l'écran | Tu es sur… | Comment tu y arrives | Comment tu en sors |
|---|---|---|---|
| `PS C:\Users\bruno>` | ton **PC** (PowerShell) | tu ouvres PowerShell | — |
| `tp@srv-app:~$` | **srv-app** (passerelle Ubuntu, site B) | `ssh srv-app` depuis le PC | `exit` |
| `vyos@rtr-lab:~$` | **rtr-lab** (routeur VyOS, site A) | `ssh rtr-lab` depuis le PC | `exit` |

Dans les blocs ci-dessous, **ne tape que ce qui est après l'invite** (pas le `PS C:\Users\bruno>` ni le `tp@srv-app:~$`).

---

## A. La veille ou 10 minutes avant : préparer

**1. Démarrer le lab.** Sur Proxmox, les VM **504 rtr-lab** et **502 srv-app** doivent être allumées. Le TP ENSA doit être éteint (pas assez de RAM pour les deux).

**2. Ouvrir PowerShell.** Touche Windows, tape `PowerShell`, Entrée. La fenêtre s'ouvre directement dans ton dossier perso, avec l'invite `PS C:\Users\bruno>`. Pas besoin d'aller dans un autre dossier : toutes les commandes de la démo marchent d'ici.

**3. Agrandir le texte** pour le jury : Ctrl + molette de la souris vers le haut, puis fenêtre en plein écran (touche Windows + flèche haut).

**4. Vérifier que le tunnel est monté**, en une commande tapée sur le PC :
```
PS C:\Users\bruno> ssh srv-app "sudo swanctl --list-sas 2>/dev/null"
```
Tu dois voir une ligne `ESTABLISHED, IKEv2` et une ligne `AES_GCM_16-256/PRF_HMAC_SHA2_384/ECP_384`.

- **Rien ne s'affiche ?** Le tunnel est tombé. Relance-le (sur le PC) :
  ```
  PS C:\Users\bruno> ssh srv-app "sudo swanctl --initiate --child site-b-vers-site-a"
  ```
  puis refais la vérification.
- **`ssh` répond « Connection timed out » ?** Une VM n'est pas démarrée, ou jarvis (Proxmox) n'est pas joignable : vérifie dans l'interface Proxmox.

**5. Effacer l'écran** juste avant de passer : `cls`.

---

## B. Pendant la présentation : la démo

### Phrase d'accroche

> « Je vous ai montré les captures. Maintenant je vous montre le tunnel en vrai, sur les deux passerelles, et je vais essayer de le forcer à revenir à des algorithmes faibles. »

### Étape 0 : se connecter à srv-app

Sur le PC, tape :
```
PS C:\Users\bruno> ssh srv-app
```
L'invite devient `tp@srv-app:~$`. Tu es maintenant **sur la passerelle du site B**. Tu restes dessus jusqu'à l'étape 6.

**Ce que tu dis :** « Je suis connecté sur srv-app, l'une des deux passerelles du VPN. »

### Étape 1 : montrer la config

```
tp@srv-app:~$ grep -E "version|proposals" /etc/swanctl/conf.d/tp16-lab.conf
```

Tu vois :
```
    version = 2
    proposals = aes256gcm16-prfsha384-ecp384
        esp_proposals = aes256gcm16-ecp384
```

**Ce que tu dis :**
- « `version = 2` : cette passerelle ne parle **que IKEv2**. »
- « `proposals`, c'est la suite pour **IKE**, le canal de négociation : AES-256 en mode **GCM**, **SHA-384** pour dériver les clés, et **ECP-384** pour Diffie-Hellman, le groupe 20 sur courbe elliptique. »
- « `esp_proposals`, c'est la suite pour **ESP**, les données. Le `ecp384` à la fin, c'est la **PFS** : à chaque renouvellement des clés, on refait un Diffie-Hellman. »

> Ne tape jamais `cat` sur ce fichier : il contient la clé pré-partagée. Le `grep` n'affiche que les trois lignes utiles.

### Étape 2 : montrer que le tunnel est monté

```
tp@srv-app:~$ sudo swanctl --list-sas 2>/dev/null
```

**Ce que tu dis, en montrant chaque ligne :**
- `rtr-lab: #…, ESTABLISHED, IKEv2` → « L'**IKE SA** est établie avec rtr-lab, en IKEv2. »
- `AES_GCM_16-256/PRF_HMAC_SHA2_384/ECP_384` → « C'est la suite **réellement négociée** : celle de la config. »
- `site-b-vers-site-a: … INSTALLED, TUNNEL, ESP:AES_GCM_16-256` → « La **SA ESP**, celle qui chiffre les données, en mode tunnel. »
- `in  c…` et `out c…` → « Les deux **SPI**, un par sens : une SA IPsec ne marche que dans un sens, il en faut deux. »
- `local 10.50.2.0/24` et `remote 10.50.1.0/24` → « Les deux réseaux reliés par le tunnel. »

> Le `2>/dev/null` masque juste des avertissements sans importance (modules strongSwan non installés). Si on te le demande, c'est la réponse.

### Étape 3 : faire passer du trafic dans le tunnel

```
tp@srv-app:~$ ping -c 3 -I 10.50.2.1 10.50.1.1
tp@srv-app:~$ sudo swanctl --list-sas 2>/dev/null | grep -E "in  |out "
```
(Deux commandes : tape la première, Entrée, attends la fin du ping, puis la seconde.)

**Ce que tu dis :**
- « Je pingue le **site A depuis le site B** : 10.50.2.1 et 10.50.1.1 sont des adresses internes. »
- « Les **compteurs** de paquets et d'octets ont augmenté : le ping est passé **dans** ESP. »
- « Sur le réseau, un espion ne voit que 10.10.10.10 et 10.10.10.1 en ESP. Il ne voit ni les adresses internes ni que c'est un ping : c'est la capture de la diapo précédente. »

### Étape 4 : montrer la PFS en direct

```
tp@srv-app:~$ sudo swanctl --rekey --child site-b-vers-site-a 2>/dev/null
tp@srv-app:~$ sudo swanctl --list-sas 2>/dev/null
```

La première commande répond `rekey completed successfully`.

**Ce que tu dis :**
- « Je force le **renouvellement des clés** de l'ESP. Normalement il se fait tout seul, environ toutes les heures. »
- « L'ancienne SA est passée en `DELETED`, la nouvelle est `INSTALLED`, avec **de nouveaux SPI**. »
- « La nouvelle affiche `ESP:AES_GCM_16-256/ECP_384`. Le `/ECP_384` prouve qu'**un nouveau Diffie-Hellman** a eu lieu. C'est ça, la PFS : si quelqu'un vole les clés d'aujourd'hui, il ne déchiffre ni celles d'avant ni celles d'après. »

### Étape 5 : essayer de forcer IKEv1

```
tp@srv-app:~$ sudo ipsec-demo ikev1
```

Tu vois :
```
-> swanctl --initiate --ike demo-ikev1   (IKEv1, aes256-sha256-modp2048)
   initiate failed: establishing IKE_SA 'demo-ikev1' failed
   [IKE] initiating Main Mode IKE_SA demo-ikev1[..] to 10.10.10.1
   [IKE] received NO_PROPOSAL_CHOSEN error notify
```

**Ce que tu dis :**
- « `ipsec-demo` est un petit script que j'ai installé sur srv-app. Il crée une connexion de test **en IKEv1**, avec **la bonne clé pré-partagée** et les bonnes identités, et la lance vers rtr-lab. »
- « rtr-lab répond **NO_PROPOSAL_CHOSEN** : il refuse IKEv1, même avec le bon secret. »
- « C'est important parce qu'IKEv1 date de 1998 et qu'il est **officiellement déprécié** (RFC 9395). Son mode agressif laisse fuiter de quoi attaquer la clé pré-partagée hors ligne. »

### Étape 6 : essayer de revenir à l'ancienne suite

```
tp@srv-app:~$ sudo ipsec-demo ancienne
```

**Ce que tu dis :**
- « Cette fois c'est bien de l'**IKEv2**, mais avec l'**ancienne suite** du TP16 : AES-CBC, SHA-256 et Diffie-Hellman MODP 2048. »
- « Refus immédiat, **NO_PROPOSAL_CHOSEN**, dès le premier message. »
- « Donc un attaquant ou un équipement mal configuré **ne peut pas faire redescendre** le tunnel vers des algorithmes plus faibles. C'est la vraie preuve du durcissement. »

Puis tu quittes srv-app :
```
tp@srv-app:~$ exit
```
L'invite redevient `PS C:\Users\bruno>`.

### Étape 7 (si tu as le temps) : l'autre bout du tunnel, sur le routeur VyOS

```
PS C:\Users\bruno> ssh rtr-lab
vyos@rtr-lab:~$ show vpn ipsec sa
```

**Ce que tu dis :**
- « Voici le même tunnel vu depuis rtr-lab : **même suite** `AES_GCM_16_256/ECP_384`, sa durée de vie et ses compteurs. »
- « Les deux passerelles ont négocié **exactement la même chose** : c'est obligatoire en IPsec, sinon il n'y a pas de tunnel. »
- Si tu vois une ligne `down` et une ligne `up` : « La ligne `down` est l'ancienne SA, en cours de suppression après le renouvellement de l'étape 4. »

Puis :
```
vyos@rtr-lab:~$ exit
```

### Conclusion (une phrase)

> « Avec trois lignes de config de chaque côté, on passe à IKEv2 seul, AES-GCM et Diffie-Hellman elliptique avec PFS, et on vient de voir en direct que tout retour en arrière est refusé. »

---

## C. Si ça coince pendant la démo

| Ce qui se passe | Ce que tu fais |
|---|---|
| Tu ne sais plus sur quelle machine tu es | Regarde l'invite (tableau en haut). En cas de doute, tape `exit` jusqu'à revoir `PS C:\Users\bruno>`. |
| `ssh srv-app` ne répond pas | Le lab n'est pas joignable : passe directement aux diapos « Preuve 1 / 2 / 3 », qui montrent les mêmes résultats en capture. |
| `swanctl --list-sas` n'affiche rien | Le tunnel s'est coupé. Tape `ping -c 3 -I 10.50.2.1 10.50.1.1` : le premier paquet relance la négociation (il est perdu, c'est normal), puis réessaie. |
| Faute de frappe | Flèche haut pour rappeler la commande, corrige, Entrée. |

## D. Questions probables du jury

| Question | Réponse courte |
|---|---|
| Pourquoi GCM plutôt que CBC + HMAC ? | GCM chiffre **et** authentifie en une passe (AEAD). C'est plus rapide grâce à AES-NI et il y a moins de risques d'erreur d'assemblage. |
| Pourquoi ECP-384 et pas MODP 2048 ? | Environ 192 bits de sécurité au lieu de 112, avec une clé publique 3 fois plus petite : 96 octets au lieu de 256. |
| Pourquoi on peut lire les clés ESP ? | `ip xfrm state`, en root sur la passerelle. C'est voulu pour le TP, pour déchiffrer dans Wireshark. En production, c'est l'accès root qu'il faut protéger. |
| La PSK, c'est bien ? | C'est le maillon faible qui reste. La suite logique, ce sont des **certificats**, avec notre PKI du TP27. |
| Et le post-quantique ? | strongSwan 6 et VyOS proposent déjà **ML-KEM** comme échange de clé additionnel (RFC 9370). |
| Quelle différence avec WireGuard ? | WireGuard (TP17) se configure bien plus simplement, mais sa suite crypto est figée et il n'y a pas de négociation. |

## E. Option : la démo entièrement scriptée

Si tu préfères tout lancer d'un coup (pour répéter, par exemple), le script `demo-ipsec.ps1` est dans le dossier du dépôt sur ton PC, `C:\Users\bruno\crypto-chiffrement-tp\scripts\`. Il n'existe que sur la branche `claude/project-thread-o7mdxq` tant qu'elle n'est pas fusionnée dans `main`.

```
PS C:\Users\bruno> cd C:\Users\bruno\crypto-chiffrement-tp
PS C:\Users\bruno\crypto-chiffrement-tp> .\scripts\demo-ipsec.ps1
```

Ce script repasse d'abord le tunnel en profil « avant », puis le durcit à nouveau. Il fait une pause entre chaque étape : appuie sur Entrée pour passer à la suivante.
