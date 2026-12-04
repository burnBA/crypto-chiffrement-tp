# Antisèche : ajout des diapos « IPsec face aux autres VPN » et « Attaquer IPsec / IKEv2 »

À coller dans la partie 1 de `manip-live.md`, juste après la diapo « Limites et pistes » et avant « Démo live ».
Dans le mode slide, ces diapos se suivent ainsi : la flèche ➡️ mène à la comparaison, la flèche ⬇️ à sa sous-diapo,
puis ➡️ aux attaques (1/2) et ⬇️ à (2/2). La numérotation des diapos suivantes de l'antisèche est décalée d'autant.

---

### Diapo « IPsec face aux autres VPN » (tableau)

> « Avant la démo, je situe IPsec par rapport aux deux autres VPN qu'on croise le plus : WireGuard et OpenVPN.
> IPsec et WireGuard tournent tous les deux dans le noyau, au niveau IP, donc ils sont rapides. OpenVPN, lui, est un
> programme qui fait passer le trafic dans un tunnel TLS, c'est plus lent mais ça passe partout, même en TCP 443.
> La grosse différence avec WireGuard, c'est le choix des algorithmes : WireGuard les fige (ChaCha20, Curve25519),
> ce qui le rend très simple ; IPsec les négocie, c'est ce qui nous a permis de durcir le tunnel aujourd'hui.
> Et IPsec est un standard IETF, intégré nativement dans Windows, macOS, iOS, Android et tous les routeurs. »

📖 **Mots à connaître**
- **WireGuard** : VPN récent (2016), très court en code, algorithmes fixes, intégré au noyau Linux.
- **OpenVPN** : VPN libre qui encapsule le trafic dans du TLS (comme HTTPS), en UDP ou en TCP.
- **Couche 3** : la couche IP ; le VPN chiffre des paquets IP entiers.
- **TLS** : le protocole qui sécurise HTTPS.
- **ChaCha20 / Curve25519** : chiffrement et échange de clés modernes, choisis une fois pour toutes par WireGuard.
- **AES-NI** : instructions du processeur qui accélèrent AES.
- **IETF / RFC** : l'organisme qui normalise Internet, et ses documents de référence (IKEv2 = RFC 7296).

### Sous-diapo « Les points forts d'IPsec »

> « Ce que j'en retiens comme points forts : c'est un standard, donc un VyOS parle à un strongSwan, un Cisco ou un
> Fortinet ; il est déjà présent partout, rien à installer ; il a l'agilité cryptographique, on vient de passer de
> CBC et MODP à GCM et courbes elliptiques sans changer de protocole ; il tourne dans le noyau ; et il est prêt pour
> le post-quantique avec la RFC 9370. Le revers, c'est la complexité : la plupart des problèmes IPsec sont des
> erreurs de configuration. »

📖 **Mots à connaître**
- **Interopérable** : des équipements de marques différentes peuvent monter un tunnel ensemble.
- **Agilité cryptographique** : pouvoir changer d'algorithme sans changer de protocole.
- **Post-quantique** : algorithmes conçus pour résister à un futur ordinateur quantique.
- **ML-KEM** : l'échange de clés post-quantique normalisé par le NIST (ex-Kyber).
- **RFC 9370** : permet d'ajouter à IKEv2 des échanges de clés supplémentaires, par exemple ML-KEM en plus d'ECP.

---

### Diapo « Attaquer IPsec / IKEv2 (1/2) »

> « Pour être complet, je présente les angles d'attaque connus, uniquement pour comprendre ce que le durcissement
> protège. D'abord la reconnaissance : un outil comme ike-scan sonde la passerelle et devine l'éditeur et les
> algorithmes acceptés. Ensuite le dictionnaire hors ligne sur la clé pré-partagée : si l'attaquant récupère un
> échange authentifié, il peut tester des mots de passe chez lui sans limite ; d'où une PSK longue et aléatoire, ou
> des certificats. Le repli, ou downgrade, c'est pousser les passerelles vers une suite faible : c'est exactement ce
> que la preuve 2 montre comme refusé. Et une attaque de recherche de 2018 a montré que réutiliser la même clé RSA
> entre IKEv1 et IKEv2 permettait de forger des signatures : d'où pas d'IKEv1 et une clé par usage. »

📖 **Mots à connaître**
- **ike-scan** : outil qui envoie des messages IKE pour identifier une passerelle VPN.
- **PSK (Pre-Shared Key)** : mot de passe partagé entre les deux passerelles.
- **Attaque par dictionnaire hors ligne** : tester des milliers de mots de passe sur une capture, sans contacter la cible.
- **Aggressive Mode** : mode rapide d'IKEv1 qui envoie un hash de la PSK en clair, donc attaquable.
- **Downgrade (repli)** : forcer l'usage d'une version ou d'algorithmes plus faibles.
- **Bleichenbacher** : famille d'attaques qui exploitent les messages d'erreur d'un déchiffrement RSA comme « oracle ».
- **Oracle** : un service qui répond oui ou non et laisse fuir de l'information à chaque réponse.
- **CVE** : identifiant public d'une faille de sécurité (ici CVE-2018-0131 chez Cisco).

### Sous-diapo « Attaquer IPsec / IKEv2 (2/2) »

> « Il reste le déni de service : inonder la passerelle de demandes IKE_SA_INIT, chacune coûte un calcul
> Diffie-Hellman ; IKEv2 répond avec des cookies et des limites. Le vol de clés sur la passerelle : c'est ce qu'on a
> fait dans le TP avec ip xfrm state pour déchiffrer dans Wireshark ; un attaquant root peut faire pareil, d'où le
> durcissement des machines, et la PFS limite les dégâts à une seule période de clés. Enfin les failles
> d'implémentation, qui se corrigent par les mises à jour. Le message à retenir : personne ne casse AES-GCM ou
> ECP-384, les attaques réalistes visent le mot de passe, la configuration, la machine ou le code. »

📖 **Mots à connaître**
- **Déni de service (DoS)** : saturer un service pour le rendre indisponible.
- **Cookie IKEv2** : jeton que la passerelle demande de renvoyer avant de faire le calcul coûteux, pour écarter les fausses adresses.
- **Puzzle (RFC 8019)** : petit calcul imposé au client pour ralentir une inondation.
- **ip xfrm state** : commande Linux qui affiche les SA ESP du noyau, clés comprises (accès root).
- **PFS (Perfect Forward Secrecy)** : chaque renouvellement de clés repart d'un nouveau Diffie-Hellman, une clé volée ne déchiffre pas le passé.
- **Faille d'implémentation** : bug dans le logiciel (strongSwan, VyOS), pas dans le protocole.

---

### Questions possibles du jury

- *« Pourquoi pas WireGuard ? »* : plus simple et très rapide, mais algorithmes figés, pas de standard IETF, et pas
  natif sur les routeurs ni sur Windows ; pour un site à site entre équipements variés, IPsec reste la référence.
- *« IPsec a-t-il déjà été cassé ? »* : pas le chiffrement. Les attaques connues visent IKEv1, les PSK faibles,
  la réutilisation de clés ou des bugs de code, c'est pour ça qu'on a coupé IKEv1 et choisi des suites fortes.

### Sources

- Felsch, Grothe, Schwenk, Czubak, Szymanek, « The Dangers of Key Reuse: Practical Attacks on IPsec IKE », USENIX Security 2018 : https://www.usenix.org/conference/usenixsecurity18/presentation/felsch
- CVE-2018-5389 (dictionnaire hors ligne sur la PSK en IKEv1 Main Mode) : https://access.redhat.com/security/cve/CVE-2018-5389
- RFC 7296 (IKEv2) : https://www.rfc-editor.org/rfc/rfc7296.html
- RFC 8019 (protection d'IKEv2 contre le déni de service) : https://www.rfc-editor.org/rfc/rfc8019.html
- RFC 9370 (échanges de clés multiples dans IKEv2) : https://www.rfc-editor.org/rfc/rfc9370.html
