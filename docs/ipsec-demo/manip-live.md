# Présentation + démo live IPsec : l'antisèche complète

Deux parties : **1. ce que tu dis pendant les slides HackMD** (environ 10 minutes), puis **2. la démo live** (environ 5 minutes).

Slides en mode présentation : **https://hackmd.io/p/DSyKskO7TgiLMFLk8RjhBw** (ouvre-le dans ton navigateur, connecté à ton compte HackMD, car la note est privée), puis touche **F** pour le plein écran. **Flèche droite** = diapo suivante ; quand une flèche **vers le bas** apparaît en bas à droite, il y a une sous-diapo : **flèche bas** pour la voir.

---

# Partie 1 : ce que tu dis, diapo par diapo

Le texte entre guillemets (dans les encadrés) est à dire ; tu peux le reformuler avec tes mots. Les *notes en italique* sont pour toi. À la fin de chaque diapo, la liste 📖 **Mots à connaître** explique en une ligne les termes techniques de la diapo, pour que tu puisses répondre si on te demande « c'est quoi … ? ».

### Diapo 1 : titre « IPsec / IKEv2 »

> « Bonjour. Je vais vous présenter IPsec, le protocole qui sert à monter des VPN entre deux sites. D'abord je vous explique comment il fonctionne, ensuite je vous montre comment j'ai durci le tunnel IPsec de notre lab, avec des captures avant et après, et je termine par une démo en direct. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **IPsec** : « IP security » : ensemble de protocoles qui chiffre et authentifie les paquets IP entre deux machines ou deux réseaux.
- **IKEv2** : Internet Key Exchange version 2 : le protocole qui négocie les algorithmes et fabrique les clés d'IPsec (version 1 = ancienne).
- **VPN** : Virtual Private Network : un « tunnel » chiffré qui relie des réseaux à travers un réseau non sûr comme Internet.
- **Site à site** : VPN qui relie deux réseaux entiers (deux agences), par opposition au VPN « nomade » d'un seul PC.
- **Durcir** : Renforcer la sécurité d'une config : algorithmes plus forts, options faibles désactivées.

### Diapo 2 : « Au programme »

> « Le plan : à quoi sert IPsec, ses briques de base, comment deux passerelles négocient le tunnel avec IKEv2, le rôle de Diffie-Hellman et de la PFS. Puis notre tunnel avant, le durcissement, les preuves en captures, une comparaison avec les autres VPN et les attaques connues, et enfin la démo. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **SA** : Security Association : l'accord entre les deux passerelles (algorithmes + clés + durée), détaillé diapo 6.
- **Diffie-Hellman** : Méthode pour fabriquer une clé secrète commune sans l'envoyer, détaillée diapo 9.
- **PFS** : Perfect Forward Secrecy : de nouvelles clés indépendantes à chaque renouvellement, détaillée diapo 9.

### Diapo 3 : « IPsec, c'est quoi ? » (schéma des deux sites)

> « Le principe : on a deux réseaux, le site A et le site B, qui veulent communiquer à travers un réseau qui n'est pas sûr, typiquement Internet. Chaque site a une passerelle : chez nous rtr-lab, un routeur VyOS, et srv-app, un serveur Ubuntu avec strongSwan. Entre les deux, on monte un tunnel IPsec. »
>
> *(montre l'encadré rouge)* « Un espion sur le réseau voit seulement les deux passerelles et des paquets ESP. Il ne voit ni les adresses des postes internes, ni s'il s'agit d'un ping, d'une page web ou d'un fichier, ni bien sûr les données. »
>
> « Et l'intérêt, c'est que ça protège **tout** le trafic IP entre les deux sites, quelle que soit l'application. »

*Flèche bas* → **Sous-diapo « IPsec ou TLS ? »**

> « On peut comparer avec TLS, le S de HTTPS. TLS protège **une connexion** d'une application. IPsec travaille plus bas, au niveau réseau, et protège **tout un réseau**, sans que les applications aient besoin de le savoir. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **VyOS** : Système d'exploitation de routeur, libre, basé sur Linux (Debian). Il se configure en lignes de commande `set …`, comme un routeur Cisco ou Juniper. C'est notre rtr-lab.
- **strongSwan** : Logiciel libre qui implémente IPsec/IKE sous Linux. VyOS l'utilise en interne ; sur srv-app on le pilote avec la commande `swanctl`.
- **Ubuntu** : Distribution Linux ; srv-app tourne sous Ubuntu 24.04.
- **Passerelle** : Machine en bordure d'un réseau qui chiffre ce qui sort vers l'autre site et déchiffre ce qui arrive.
- **ESP** : Encapsulating Security Payload : le format des paquets chiffrés d'IPsec (diapo 4).
- **Couche réseau (IP)** : Couche 3 du modèle OSI, celle des adresses IP et du routage. Tout ce qui est au-dessus (TCP, UDP, HTTP…) est donc protégé.
- **TLS** : Transport Layer Security : le chiffrement du HTTPS ; il protège une connexion d'une application, pas tout le réseau.
- **HTTPS** : HTTP chiffré avec TLS, le cadenas du navigateur.

### Diapo 4 : « Les trois briques »

> « IPsec repose sur deux protocoles. **IKE**, sur UDP 500 et 4500, c'est la négociation : les deux passerelles se mettent d'accord sur les algorithmes, s'authentifient, et fabriquent les clés. **ESP**, protocole IP numéro 50, c'est ce qui transporte les données chiffrées. »
>
> « Il existe aussi AH, qui ne fait que de l'intégrité sans chiffrer : on ne l'utilise quasiment plus. »
>
> « Pour retenir : IKE, c'est le **plan de contrôle**, ESP le **plan de données**. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **IKE** : Internet Key Exchange : le protocole de négociation d'IPsec (choix des algorithmes, authentification, création des clés).
- **UDP 500 / 4500** : Ports utilisés par IKE. Le 4500 sert aussi quand il y a du NAT (traduction d'adresses) sur le chemin.
- **Protocole IP 50** : Numéro qui identifie ESP dans l'en-tête IP (comme 6 = TCP, 17 = UDP, 1 = ICMP).
- **AH** : Authentication Header : vérifie l'intégrité mais ne chiffre pas ; presque plus utilisé.
- **Intégrité** : Garantie que le paquet n'a pas été modifié en route.
- **Plan de contrôle / plan de données** : Contrôle = la partie qui négocie et organise (IKE) ; données = la partie qui transporte le trafic (ESP).

### Diapo 5 : « Mode tunnel » (schéma du paquet)

> « En haut, le paquet d'origine, envoyé par un poste du site B vers le site A : son en-tête IP avec les adresses internes, puis le ping, puis les données. »
>
> « La passerelle chiffre ce paquet **en entier**, adresses comprises, avec AES-GCM. Puis elle l'emballe : un nouvel en-tête IP avec les adresses des passerelles, un en-tête ESP, et à la fin l'**ICV**, un sceau d'intégrité. »
>
> « En clair, il reste seulement le **SPI**, qui dit au destinataire quelle clé utiliser, et un **numéro de séquence** contre le rejeu. Si un seul bit est modifié en route, l'ICV ne correspond plus et le paquet est rejeté. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Mode tunnel** : Mode IPsec où le paquet entier est chiffré et emballé dans un nouveau paquet IP (le plus utilisé entre deux sites).
- **Mode transport** : L'autre mode : seule la charge utile est chiffrée, l'en-tête IP d'origine reste visible (utilisé entre deux machines).
- **En-tête** : Le début d'un paquet, qui contient les informations de livraison (adresses, numéro de protocole…).
- **Encapsuler** : Mettre un paquet à l'intérieur d'un autre, comme une lettre dans une deuxième enveloppe.
- **AES-GCM** : AES = l'algorithme de chiffrement standard ; GCM = un mode qui chiffre et vérifie l'intégrité en même temps.
- **ICV** : Integrity Check Value : le « sceau » à la fin du paquet ESP qui prouve qu'il n'a pas été modifié.
- **SPI** : Security Parameter Index : numéro de 32 bits, en clair, qui indique au destinataire quelle SA (donc quelle clé) utiliser.
- **Numéro de séquence / anti-rejeu** : Compteur qui augmente à chaque paquet ; un paquet déjà vu (rejoué par un attaquant) est rejeté.
- **IV** : Initialization Vector : valeur aléatoire qui fait qu'un même message chiffré deux fois donne deux résultats différents.
- **Bourrage (padding)** : Octets ajoutés pour arriver à la bonne taille avant le chiffrement.

### Diapo 6 : « SA, SPI, SAD »

> « Une **SA**, Security Association, c'est un contrat entre les deux passerelles : quels algorithmes, quelles clés, pour combien de temps. Une SA ne marche que **dans un sens**, donc un tunnel, c'est une SA pour IKE plus **deux SA ESP**, une par sens. »
>
> « Le SPI, c'est le numéro de la SA, écrit en clair dans chaque paquet. Sous Linux, les SA sont stockées dans le noyau : la commande `ip xfrm state` les affiche, clés comprises. C'est grâce à ça qu'on a pu déchiffrer le trafic dans Wireshark pour le TP. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **SA (Security Association)** : « Contrat » à sens unique : algorithmes + clés + durée de vie.
- **SAD** : Security Association Database : la base où le système range les SA actives.
- **Noyau / xfrm** : Le noyau est le cœur de Linux ; xfrm est la partie du noyau qui chiffre/déchiffre IPsec et stocke les SA.
- **`ip xfrm state`** : Commande Linux qui affiche les SA du noyau (clés comprises, en root).
- **Sel (salt)** : Petite valeur (32 bits) ajoutée à la clé AES-GCM pour fabriquer les IV ; elle fait partie du matériel de clé.
- **Wireshark** : Logiciel d'analyse de trafic réseau ; il affiche le contenu des paquets capturés.

### Diapo 7 : « IKEv2 en quatre échanges » (schéma en flèches)

> « Voici comment le tunnel se monte, en quatre messages seulement. »
>
> *(partie rouge)* « Premier échange, **IKE_SA_INIT**, **en clair** : srv-app propose ses algorithmes, rtr-lab choisit, et chacun envoie sa clé publique Diffie-Hellman. À partir de là, les deux calculent un secret commun. »
>
> *(partie verte)* « Deuxième échange, **IKE_AUTH**, déjà **chiffré** grâce à ce secret : chacun prouve son identité, ici avec une clé pré-partagée, et on crée la première SA ESP. »
>
> *(partie bleue)* « Ensuite, CREATE_CHILD_SA sert à renouveler les clés, et INFORMATIONAL à supprimer une SA ou signaler une erreur. »
>
> *(ligne du bas)* « Point important pour la suite : si aucune proposition ne convient, la réponse est **NO_PROPOSAL_CHOSEN** et il n'y a pas de tunnel. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **IKE_SA_INIT** : 1er échange IKEv2, en clair : propositions d'algorithmes, clés publiques Diffie-Hellman, nonces.
- **Nonce** : Nombre aléatoire à usage unique, ajouté pour que chaque négociation soit différente.
- **IKE SA** : La SA qui protège la négociation IKE elle-même (différente des SA ESP qui protègent les données).
- **IKE_AUTH** : 2e échange, chiffré : identités, preuve d'authentification, création de la 1re SA ESP.
- **PSK** : Pre-Shared Key, clé pré-partagée : un mot de passe secret configuré à l'avance sur les deux passerelles.
- **CREATE_CHILD_SA** : Échange pour créer ou renouveler une SA ESP (la « SA enfant »).
- **INFORMATIONAL** : Messages de service : suppression de SA, erreurs, vérification que l'autre est vivant (DPD = Dead Peer Detection).
- **NO_PROPOSAL_CHOSEN** : Réponse d'erreur IKE : « aucune de tes propositions d'algorithmes ne me convient » → pas de tunnel.

### Diapo 8 : « Une suite cryptographique » (tableau)

> « Une proposition IKE combine quatre choses : un algorithme de **chiffrement**, un d'**intégrité**, une fonction pour **dériver les clés**, la PRF, et un groupe **Diffie-Hellman**. »
>
> « Dans la colonne Après : AES-GCM fait à la fois le chiffrement **et** l'intégrité, c'est ce qu'on appelle de l'**AEAD**. Donc plus besoin d'HMAC à part. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Suite cryptographique** : La combinaison complète d'algorithmes utilisée : chiffrement + intégrité + PRF + Diffie-Hellman.
- **AES-256-CBC** : AES avec clé de 256 bits en mode CBC (Cipher Block Chaining) : chiffre bloc par bloc, sans intégrité intégrée.
- **HMAC-SHA-256-128** : Code d'authentification basé sur le hachage SHA-256, tronqué à 128 bits : sert à vérifier l'intégrité.
- **SHA-256 / SHA-384** : Fonctions de hachage (empreinte) de 256 et 384 bits.
- **PRF** : Pseudo-Random Function : fonction qui dérive toutes les clés à partir du secret Diffie-Hellman.
- **MODP 2048 / groupe 14** : Diffie-Hellman « classique » sur des nombres de 2048 bits (modulo un grand nombre premier).
- **ECP-384 / groupe 20** : Diffie-Hellman sur une courbe elliptique de 384 bits : plus sûr et plus compact.
- **AEAD** : Authenticated Encryption with Associated Data : chiffrement qui garantit aussi l'intégrité (ex. AES-GCM).
- **ICV 16 o** : Sceau d'intégrité de 16 octets (128 bits).

### Diapo 9 : « Diffie-Hellman et PFS » (schéma)

> *(partie 1)* « Diffie-Hellman permet à deux machines d'obtenir **le même secret sans jamais l'envoyer**. Chacune garde un nombre secret et publie une valeur calculée à partir de lui. En combinant son secret avec la valeur de l'autre, chacune tombe sur le même résultat. L'espion voit passer les deux valeurs publiques, mais ne peut pas retrouver les secrets : c'est un problème mathématique trop difficile, ici sur une courbe elliptique de 384 bits. »
>
> *(partie 2)* « La **PFS**, Perfect Forward Secrecy : à chaque renouvellement des clés, environ toutes les heures, on refait un Diffie-Hellman **neuf**. Résultat : si quelqu'un vole les clés de la période 2, il ne déchiffre que la période 2. Ni le passé, ni le futur. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Secret / clé publique** : Chaque machine garde un nombre secret et publie un nombre calculé à partir de lui ; on ne peut pas retrouver le secret à partir du public.
- **a·G, b·G** : Notation sur courbe elliptique : on « multiplie » un point de départ G (connu de tous) par le secret.
- **Logarithme discret** : Le problème mathématique difficile qui empêche de retrouver le secret à partir de la valeur publique.
- **Courbe elliptique** : Objet mathématique utilisé en cryptographie ; il donne la même sécurité que les méthodes classiques avec des clés bien plus petites.
- **Rekey** : Renouvellement des clés d'une SA (ici environ toutes les heures).
- **Forward secrecy** : « Confidentialité persistante » : compromettre une clé aujourd'hui ne révèle pas le trafic passé.

### Diapo 10 : « Notre lab »

> « Concrètement, dans notre lab : le site A est une interface virtuelle sur le routeur VyOS, le site B une interface virtuelle sur srv-app. L'authentification se fait par clé pré-partagée. J'ai capturé le trafic sur srv-app avec tcpdump, puis je l'ai analysé dans Wireshark. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Interface dummy** : Fausse carte réseau virtuelle sous Linux ; on s'en sert pour simuler un réseau de site (dum0, siteb).
- **Identité** : Le nom sous lequel une passerelle se présente dans IKE ; ici simplement son adresse IP.
- **tcpdump** : Outil en ligne de commande qui capture les paquets réseau dans un fichier (.pcap).
- **Kali** : Distribution Linux orientée sécurité ; c'est notre poste d'analyse (Wireshark).
- **pcap** : Format de fichier des captures réseau, lisible par Wireshark.

### Diapo 11 : « Avant : la config du TP16 »

> « Voici la configuration de départ, celle du TP16, des deux côtés : IKEv2, AES-256 en mode CBC, SHA-256, et Diffie-Hellman groupe 14, c'est-à-dire MODP 2048 bits. Ça fonctionne et ce n'est pas faux, mais on peut faire mieux. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **swanctl.conf / tp16-lab.conf** : Fichier de configuration de strongSwan sur srv-app.
- **proposals / esp_proposals** : Les suites proposées pour IKE et pour ESP, écrites « algo-hachage-groupe DH ».
- **ike-group / esp-group** : Sur VyOS, les blocs de config qui regroupent les paramètres d'IKE et d'ESP.
- **dh-group 14** : Le groupe Diffie-Hellman MODP 2048 bits, en numérotation officielle.

### Diapo 12 : « Pourquoi durcir ? »

> « Pourquoi changer ? IKEv1, l'ancienne version du protocole, date de 1998 et est officiellement dépréciée depuis 2023. Il faut s'assurer qu'elle est refusée. »
>
> « MODP 2048, c'est environ **112 bits** de sécurité. ECP-384, une courbe elliptique, c'est environ **192 bits**, avec des clés presque trois fois plus petites. »
>
> « AES-GCM chiffre et authentifie en une seule passe, et c'est accéléré par le processeur. Et SHA-384 est cohérent avec le niveau d'ECP-384. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Déprécié** : Officiellement déconseillé par les standards : à ne plus utiliser.
- **RFC** : Request For Comments : les documents officiels qui définissent les protocoles d'Internet (ici RFC 9395 qui déprécie IKEv1).
- **Aggressive Mode** : Mode rapide d'IKEv1 qui envoie un hash dérivé de la PSK : un attaquant peut le capturer et tester des mots de passe hors ligne.
- **Hors ligne** : Attaque faite tranquillement sur son PC, sans plus interagir avec la cible, donc sans limite d'essais.
- **Bits de sécurité** : Mesure de la difficulté à casser : 112 bits = environ 2^112 essais ; chaque bit en plus double l'effort.
- **AES-NI** : Instructions du processeur qui accélèrent AES en matériel.

### Diapo 13 : « Après : la config durcie »

> « La nouvelle configuration : IKEv2 seul, AES-256-GCM, SHA-384, et groupe 20, ECP-384, pour IKE **et** pour la PFS de l'ESP. Je l'ai appliquée des deux côtés, sur strongSwan et sur VyOS, parce que les deux passerelles doivent proposer exactement la même chose. »
>
> « Avant de toucher à quoi que ce soit, j'ai pris un **snapshot Proxmox** des deux VM, pour pouvoir revenir en arrière. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **aes256gcm16** : Notation strongSwan : AES-256-GCM avec un sceau (ICV) de 16 octets. Sur VyOS, c'est `aes256gcm128` (128 bits = 16 octets).
- **prfsha384** : PRF basée sur SHA-384.
- **ecp384** : Groupe Diffie-Hellman 20, courbe elliptique 384 bits.
- **key-exchange ikev2** : Option VyOS qui force IKEv2.
- **pfs dh-group20** : Option VyOS : refaire un Diffie-Hellman ECP-384 à chaque renouvellement de SA ESP.
- **Snapshot Proxmox** : Photo instantanée d'une VM dans Proxmox (notre hyperviseur) pour pouvoir revenir en arrière.
- **Proxmox** : Logiciel de virtualisation qui fait tourner toutes les machines du lab.

### Diapo 14 : « Avant / après en un coup d'œil » (schéma deux colonnes)

> « Le résumé : à gauche avant, à droite après. On gagne en sécurité, de 112 à 192 bits, et en plus c'est **plus léger** : le premier message IKE passe de 506 à 338 octets, et chaque paquet ESP de 170 à 154 octets. »
>
> « Et surtout, dernière ligne : l'ancienne suite est maintenant **refusée**. »

*Flèche bas* → **Sous-diapo « les suites exactes »** : *seulement si on te pose une question de détail ; sinon passe.*

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Octet** : 8 bits ; unité de taille des paquets.
- **Messages plus petits** : La clé publique ECP-384 fait 96 octets contre 256 pour MODP 2048, d'où des paquets IKE plus légers.

### Diapo 15 : « Capture : IKE_SA_INIT avant »

> « Voici le premier message IKE, en clair, capturé dans Wireshark avant le durcissement. On lit les quatre transformations proposées : AES-CBC, HMAC-SHA-256 pour l'intégrité, SHA-256 pour la PRF, et en bas le groupe MODP 2048. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Transform** : Dans IKE, une « brique » de la proposition : un algorithme (ENCR, INTEG, PRF ou KE).
- **ENCR / INTEG / PRF / KE** : Les 4 types de transform : chiffrement, intégrité, dérivation de clés, échange de clés (Diffie-Hellman).
- **Initiator / Responder** : Celui qui démarre la négociation (srv-app) et celui qui répond (rtr-lab).

### Diapo 16 : « Capture : IKE_SA_INIT après »

> « Le même message après : plus que **trois** transformations. AES-GCM, qui inclut l'intégrité, PRF SHA-384, et le groupe 20, ECP 384 bits. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Transform ID** : Le numéro officiel de l'algorithme dans le protocole (ex. 20 = AES-GCM avec ICV 16 octets).
- **384-bit random ECP group (20)** : Nom officiel du groupe Diffie-Hellman 20 : courbe elliptique NIST P-384.

### Diapo 17 : « Capture : ESP déchiffré avant »

> « Ici un paquet ESP, que j'ai déchiffré dans Wireshark avec les clés lues sur la passerelle. En haut, ce que tout le monde voit : SPI, numéro de séquence, données chiffrées. Une fois déchiffré, on retrouve le paquet IP interne, 10.50.2.1 vers 10.50.1.1, et le ping. En mode CBC, l'IV fait 16 octets et l'intégrité vient de HMAC-SHA-256. »

*Flèche bas* → **Sous-diapo « ESP déchiffré après »**

> « Après le durcissement : l'IV ne fait plus que 8 octets, l'ICV vient d'AES-GCM, et il n'y a presque plus de bourrage. Dans les données du ping, on retrouve le motif que j'avais mis exprès : IPSEC-APRES-2026, écrit en hexadécimal. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Déchiffré dans Wireshark** : En lui donnant les clés lues avec `ip xfrm state` (possible seulement parce qu'on contrôle le lab).
- **ICMP / ping** : Protocole de test réseau ; « ping » envoie un Echo request et attend un Echo reply.
- **Hexadécimal** : Écriture des octets en base 16 (0-9, a-f) ; « 49 50 53 » = « IPS ».
- **RFC 4106** : Le standard qui décrit l'usage d'AES-GCM dans ESP.

### Diapo 18 : « Preuve 1 : IKEv1 refusé »

> « Première preuve : depuis srv-app, j'ai tenté une connexion en **IKEv1**, avec la **bonne** clé pré-partagée. rtr-lab répond NO-PROPOSAL-CHOSEN : il refuse IKEv1, même avec le bon secret. »
>
> *Si on te demande : la config du TP16 était déjà en IKEv2 seul, donc IKEv1 était aussi refusé avant. Le durcissement le rend explicite des deux côtés.*

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Main Mode** : Mode « normal » d'IKEv1 (6 messages) ; ici utilisé pour la tentative refusée.
- **Notification** : Message d'information ou d'erreur dans IKE, comme NO-PROPOSAL-CHOSEN.
- **Journal (log)** : Fichier où le service note ce qu'il fait ; ici « no IKE config found » côté rtr-lab.

### Diapo 19 : « Preuve 2 : l'ancienne suite est refusée »

> « Deuxième preuve, la plus importante : une tentative en IKEv2, mais avec l'**ancienne** suite, CBC et MODP 2048. Refus immédiat, dès le premier message. Ça veut dire qu'on ne peut pas forcer le tunnel à redescendre vers des algorithmes plus faibles. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Repli (downgrade)** : Attaque ou erreur qui fait revenir une connexion vers des algorithmes plus faibles ; ici impossible.
- **Proposition** : La liste d'algorithmes qu'une passerelle annonce dans IKE_SA_INIT.

### Diapo 20 : « Preuve 3 : la PFS au renouvellement »

> « Troisième preuve : j'ai forcé le renouvellement des clés. L'ancienne SA est supprimée, la nouvelle a de **nouveaux SPI**, et elle affiche `/ECP_384` : un nouveau Diffie-Hellman a bien eu lieu. C'est la PFS en action. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **DELETED / INSTALLED** : États d'une SA : supprimée (ancienne) ou en service (nouvelle).
- **`swanctl --rekey`** : Commande strongSwan qui force le renouvellement immédiat d'une SA.
- **/ECP_384** : Indique qu'un échange Diffie-Hellman ECP-384 a servi à créer cette SA : la preuve de la PFS.

### Diapo 21 : « Limites et pistes »

> « Il reste des limites. La clé pré-partagée est le maillon faible : l'étape suivante serait des certificats, avec la PKI qu'on a montée au TP27. Côté post-quantique, strongSwan 6 et VyOS proposent déjà ML-KEM en complément du Diffie-Hellman. Et WireGuard, qu'on a vu au TP17, fait la même chose avec une config bien plus simple, mais sans possibilité de choisir les algorithmes. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Certificat** : Carte d'identité numérique signée par une autorité (PKI), plus solide qu'un mot de passe partagé.
- **PKI** : Public Key Infrastructure : l'ensemble autorité de certification + certificats + listes de révocation (TP27).
- **Post-quantique** : Cryptographie conçue pour résister aux futurs ordinateurs quantiques, qui casseraient Diffie-Hellman et RSA.
- **ML-KEM** : Algorithme d'échange de clé post-quantique standardisé par le NIST (ex-Kyber).
- **RFC 9370** : Standard qui permet d'ajouter plusieurs échanges de clés dans IKEv2 (ex. ECP-384 + ML-KEM).
- **Root** : Le compte administrateur sous Linux, qui a tous les droits.
- **WireGuard** : Autre protocole de VPN, récent et très simple, avec des algorithmes fixes (TP17).

### Diapo 22 : « IPsec face aux autres VPN » (tableau)

*Dans le mode slide : flèche ➡️ pour arriver ici, puis flèche ⬇️ pour la sous-diapo « Les points forts d'IPsec ».*

> « Avant la démo, je situe IPsec par rapport aux deux autres VPN qu'on croise le plus : WireGuard et OpenVPN. IPsec et WireGuard tournent tous les deux dans le noyau, au niveau IP, donc ils sont rapides. OpenVPN, lui, est un programme qui fait passer le trafic dans un tunnel TLS : c'est plus lent, mais ça passe partout, même en TCP 443. La grosse différence avec WireGuard, c'est le choix des algorithmes : WireGuard les fige, ce qui le rend très simple ; IPsec les négocie, et c'est ce qui nous a permis de durcir le tunnel aujourd'hui. Enfin, IPsec est un standard IETF, intégré nativement dans Windows, macOS, iOS, Android et tous les routeurs. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **OpenVPN** : VPN libre qui encapsule le trafic dans du TLS (comme HTTPS), en UDP ou en TCP.
- **Couche 3** : La couche IP : le VPN chiffre des paquets IP entiers.
- **Noyau** : Le cœur du système d'exploitation ; ce qui y tourne est plus rapide qu'un programme ordinaire.
- **TLS** : Le protocole qui sécurise HTTPS.
- **ChaCha20 / Curve25519** : Chiffrement et échange de clés modernes, choisis une fois pour toutes par WireGuard.
- **AES-NI** : Instructions du processeur qui accélèrent AES.
- **IETF / RFC** : L'organisme qui normalise Internet, et ses documents de référence (IKEv2 = RFC 7296).

### Diapo 23 : « Les points forts d'IPsec » (sous-diapo, flèche ⬇️)

> « Ce que j'en retiens comme points forts : c'est un standard, donc un VyOS parle à un strongSwan, un Cisco ou un Fortinet ; il est déjà présent partout, rien à installer ; il a l'agilité cryptographique : on vient de passer de CBC et MODP à GCM et courbes elliptiques sans changer de protocole ; il tourne dans le noyau ; et il est prêt pour le post-quantique avec la RFC 9370. Le revers, c'est la complexité : la plupart des problèmes IPsec sont des erreurs de configuration. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Interopérable** : Des équipements de marques différentes peuvent monter un tunnel ensemble.
- **Agilité cryptographique** : Pouvoir changer d'algorithme sans changer de protocole.
- **Fortinet / Cisco** : Grandes marques de pare-feu et de routeurs.

### Diapo 24 : « Attaquer IPsec / IKEv2 (1/2) »

*Dans le mode slide : flèche ➡️ pour arriver ici, puis flèche ⬇️ pour la partie 2/2.*

> « Pour être complet, je présente les angles d'attaque connus, uniquement pour comprendre ce que le durcissement protège. D'abord la reconnaissance : un outil comme ike-scan sonde la passerelle et devine l'éditeur et les algorithmes acceptés. Ensuite le dictionnaire hors ligne sur la clé pré-partagée : si l'attaquant récupère un échange authentifié, il peut tester des mots de passe chez lui, sans limite ; d'où une PSK longue et aléatoire, ou des certificats. Le repli, ou downgrade, c'est pousser les passerelles vers une suite faible : c'est exactement ce que la preuve 2 montre comme refusé. Et des chercheurs ont montré en 2018 que réutiliser la même clé RSA entre IKEv1 et IKEv2 permettait de forger des signatures : d'où pas d'IKEv1, et une clé par usage. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **ike-scan** : Outil qui envoie des messages IKE pour identifier une passerelle VPN.
- **Attaque par dictionnaire hors ligne** : Tester des milliers de mots de passe sur une capture, sans contacter la cible.
- **Aggressive Mode** : Mode rapide d'IKEv1 qui laisse fuir un hash de la PSK, donc attaquable.
- **Downgrade (repli)** : Forcer l'usage d'une version ou d'algorithmes plus faibles.
- **Bleichenbacher** : Famille d'attaques qui exploitent les réponses d'erreur d'un déchiffrement RSA comme « oracle ».
- **Oracle** : Un service qui répond oui ou non et laisse fuir un peu d'information à chaque réponse.
- **RSA** : Algorithme à clé publique, utilisé ici pour s'authentifier par signature.
- **CVE** : Identifiant public d'une faille de sécurité (ici CVE-2018-0131 chez Cisco).
- **USENIX** : Grande conférence de recherche en sécurité informatique.

### Diapo 25 : « Attaquer IPsec / IKEv2 (2/2) » (sous-diapo, flèche ⬇️)

> « Il reste le déni de service : inonder la passerelle de demandes IKE_SA_INIT, chacune coûte un calcul Diffie-Hellman ; IKEv2 répond avec des cookies et des limites. Le vol de clés sur la passerelle : c'est ce qu'on a fait dans le TP avec ip xfrm state pour déchiffrer dans Wireshark ; un attaquant root peut faire pareil, d'où le durcissement des machines, et la PFS limite les dégâts à une seule période de clés. Enfin les failles d'implémentation, qui se corrigent par les mises à jour. Le message à retenir : personne ne casse AES-GCM ou ECP-384 ; les attaques réalistes visent le mot de passe, la configuration, la machine ou le code. »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Déni de service (DoS)** : Saturer un service pour le rendre indisponible.
- **Cookie IKEv2** : Jeton que la passerelle demande de renvoyer avant de faire le calcul coûteux, pour écarter les fausses adresses.
- **Puzzle (RFC 8019)** : Petit calcul imposé au client pour ralentir une inondation.
- **Faille d'implémentation** : Bug dans le logiciel (strongSwan, VyOS), pas dans le protocole.

### Diapo 26 : « Démo live »

> « Maintenant je vous montre tout ça en direct, sur les vraies machines. »

*→ Passe à PowerShell et suis la **Partie 2** ci-dessous.*

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **PowerShell** : Le terminal de Windows d'où tu lances les commandes.
- **SSH** : Secure Shell : connexion chiffrée à une machine distante en ligne de commande.

### Diapo 27 : « À retenir » (à afficher après la démo)

> « Pour conclure : IPsec protège tout le trafic IP entre deux réseaux. IKE négocie et fabrique les clés, ESP protège les données. Une configuration sûre aujourd'hui, c'est IKEv2 seul, AES-GCM, un Diffie-Hellman elliptique et la PFS. Et comme les deux côtés doivent proposer la même suite, une passerelle bien configurée refuse tout retour en arrière. Merci, avez-vous des questions ? »

📖 **Mots à connaître** *(pour toi, à ne pas lire au jury)*

- **Tunnel** : Le lien chiffré entre les deux passerelles, à travers lequel passe le trafic des deux sites.


---

# Partie 2 : la démo live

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
| Pourquoi pas WireGuard pour un site à site ? | Algorithmes figés, pas de standard IETF, pas natif sur les routeurs ni sur Windows. Entre équipements variés, IPsec reste la référence. |
| IPsec a-t-il déjà été cassé ? | Pas le chiffrement. Les attaques connues visent IKEv1, les PSK faibles, la réutilisation de clés ou des bugs de code : d'où IKEv1 coupé et des suites fortes. |

## E. Option : la démo entièrement scriptée

Si tu préfères tout lancer d'un coup (pour répéter, par exemple), le script `demo-ipsec.ps1` est dans le dossier du dépôt sur ton PC, `C:\Users\bruno\crypto-chiffrement-tp\scripts\`. Il n'existe que sur la branche `claude/project-thread-o7mdxq` tant qu'elle n'est pas fusionnée dans `main`.

```
PS C:\Users\bruno> cd C:\Users\bruno\crypto-chiffrement-tp
PS C:\Users\bruno\crypto-chiffrement-tp> .\scripts\demo-ipsec.ps1
```

Ce script repasse d'abord le tunnel en profil « avant », puis le durcit à nouveau. Il fait une pause entre chaque étape : appuie sur Entrée pour passer à la suivante.
