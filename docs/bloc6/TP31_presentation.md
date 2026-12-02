# TP31 : support de la présentation (10 minutes)

Plan des 13 diapositives et texte oral (minutage entre parenthèses, 10 min au total). Les diapositives sont dans un deck Claude Slides (lien privé, exportable en PDF ou PowerPoint) ; les captures d'écran sont dans [`rapports/TP31.md`](../../rapports/TP31.md).

## 1. Une messagerie chiffrée de bout en bout, avec notre propre PKI

(30 s) Bonjour. Mon projet final : une petite application de messagerie entre un client et un serveur du lab, chiffrée en TLS 1.3, avec des certificats que j'ai émis moi-même avec la PKI du TP27. Je vais montrer que la capture réseau est illisible, puis la déchiffrer, et expliquer pourquoi c'est possible et ce que ça ne remet pas en cause.

## 2. Prouver qu’un échange est confidentiel, puis montrer où se trouvent ses clés

(30 s) Quatre briques, qui suivent la grille : PKI et TLS, captures, déchiffrement, analyse. J'ai ajouté deux choses à l'énoncé : le client est lui aussi authentifié par certificat, et la révocation est vérifiée des deux côtés.

## 3. Deux machines du lab, un tunnel authentifié des deux côtés

(40 s) Le client tourne sur Kali, où je capture aussi. Le serveur est Nginx sur srv-app ; il termine TLS, vérifie le certificat du client, et passe son identité à une petite API Flask qui n'écoute qu'en local. L'auteur d'un message vient donc du certificat, pas d'un champ que le client pourrait falsifier.

## 4. La CA intermédiaire émet quatre certificats, la CRL en retire deux

(50 s) Chaîne à deux niveaux : la racine signe l'intermédiaire, qui ne peut signer que des certificats finaux grâce à pathlen 0. Elle émet un nouveau certificat serveur en ECDSA P-256, un certificat client pour etudiant et un pour intrus, que je révoque aussitôt. La CRL contient donc 1000 et 1003. Petite difficulté : Nginx vérifie la révocation à tous les niveaux, il a fallu publier une CRL de la racine en plus.

## 5. Six directives Nginx font tout le travail

(40 s) Côté serveur, tout tient en quelques directives : la chaîne complète, TLS 1.3 seulement, pas de tickets de reprise pour garder la confidentialité persistante stricte, le TLS mutuel et la CRL. Côté client, trois lignes clés : TLS 1.3 minimum, contrôle de la CRL sur le certificat serveur, et l'export des secrets pour Wireshark.

## 6. Un seul client passe, quatre tentatives sont refusées

(50 s) J'ai rejoué cinq cas. Le client légitime fait ses quatre requêtes. Intrus a un certificat bien signé mais révoqué : refusé grâce à la CRL. Sans certificat : refusé. En TLS 1.2 : le serveur coupe dès le Client Hello. Et dans l'autre sens, si quelqu'un présente l'ancien certificat serveur révoqué, c'est le client qui refuse. Les quatre premiers cas sont dans la capture.

## 7. Ce que voit un attaquant : le Client Hello, puis des octets opaques

(60 s) Voici la capture brute dans Wireshark. Seul le Client Hello est vraiment lisible : on y voit le nom du serveur demandé, les suites, et les clés éphémères proposées, dont une hybride post-quantique. Dès le Server Hello, tout est « Application Data ». Différence majeure avec TLS 1.2 : les certificats ne passent plus en clair, donc on ne sait même pas qui est le client.

## 8. Un aller-retour, et tout est chiffré dès le Server Hello

(60 s) C'est le cœur de l'analyse. Deux messages seulement en clair : le Client Hello et le Server Hello, qui échangent des clés publiques éphémères x25519. Les deux côtés en déduisent le même secret. Tout ce qui suit est chiffré : le serveur demande un certificat client, envoie le sien, et signe toute la conversation dans Certificate Verify, ce qui prouve qu'il possède la clé privée. Le client fait pareil. Les Finished garantissent que personne n'a modifié le handshake.

## 9. Le client exporte ses secrets, Wireshark relit la session

(50 s) Pour déchiffrer, pas d'attaque : le client écrit ses secrets de session dans un fichier grâce à SSLKEYLOGFILE. Cinq secrets par session. Avec editcap je les injecte dans le pcapng : n'importe qui qui ouvre ce fichier voit le handshake complet et les requêtes HTTP.

## 10. La trame 13 : 97 octets opaques avant, un POST JSON après

(30 s) Même trame, avant et après. Sans clé : 97 octets aléatoires. Avec le fichier de clés : un POST vers l'API avec le message, y compris le mot de passe de test du labo. Dans la démo je le montre en direct dans Wireshark avec Follow HTTP Stream.

## 11. Trois mécanismes, trois garanties différentes

(60 s) Trois idées à retenir. La PKI répond à « est-ce que je parle au bon serveur, et lui au bon client ». TLS 1.3 retire les mécanismes faibles et chiffre le handshake. Et la confidentialité persistante : même si on vole un jour la clé du serveur, les sessions passées restent illisibles, parce que la clé du serveur ne sert qu'à signer. C'est pour ça que mon déchiffrement n'est possible qu'avec le fichier de clés du client, et seulement pour ces sessions-là.

## 12. Ce que ce montage ne protège pas encore

(50 s) Quatre limites honnêtes. Le SNI et les tailles restent visibles. TLS s'arrête à Nginx : le serveur peut lire les messages ; pour un vrai chiffrement de bout en bout entre utilisateurs il faudrait chiffrer chaque message pour son destinataire. La CRL est un fichier à redistribuer. Et le client proposait un échange hybride post-quantique, mais l'OpenSSL du serveur est trop ancien : une capture stockée aujourd'hui reste exposée au « récolter maintenant, déchiffrer plus tard ».

## 13. Rejouer le projet en trois commandes

(60 s, puis questions) Démo en direct : je relance la capture, on voit les refus s'afficher, puis le déchiffrement, et j'ouvre le fichier déchiffré dans Wireshark avec Follow HTTP Stream. Tout est dans le dépôt : scripts, configuration Nginx, captures et rapport. Merci, je prends vos questions. Question probable : « si on vole la clé du serveur ? » Réponse : rien, grâce à ECDHE éphémère, elle ne sert qu'à signer.
