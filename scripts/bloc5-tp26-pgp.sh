#!/bin/bash
set +e
cd ~/tp-out/bloc5/tp26
rm -rf gpg_etudiant gpg_binome; mkdir -p gpg_etudiant gpg_binome; chmod 700 gpg_etudiant gpg_binome
ge="$PWD/gpg_etudiant"; gb="$PWD/gpg_binome"
echo "===== 1. Generation des cles (Ed25519, binome signature + chiffrement) ====="
GNUPGHOME="$ge" gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "Etudiant Labo <etudiant@lab.local>" ed25519 cert,sign 0 2>/dev/null
fpe=$(GNUPGHOME="$ge" gpg --list-keys --with-colons etudiant@lab.local | awk -F: '/^fpr/{print $10; exit}')
GNUPGHOME="$ge" gpg --batch --pinentry-mode loopback --passphrase '' --quick-add-key "$fpe" cv25519 encr 0 2>/dev/null
GNUPGHOME="$gb" gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "Binome Labo <binome@lab.local>" ed25519 cert,sign 0 2>/dev/null
fpb=$(GNUPGHOME="$gb" gpg --list-keys --with-colons binome@lab.local | awk -F: '/^fpr/{print $10; exit}')
GNUPGHOME="$gb" gpg --batch --pinentry-mode loopback --passphrase '' --quick-add-key "$fpb" cv25519 encr 0 2>/dev/null
echo "Trousseau etudiant :"; GNUPGHOME="$ge" gpg --list-keys --keyid-format short etudiant@lab.local 2>/dev/null | grep -E 'pub|uid|sub'
echo "Trousseau binome   :"; GNUPGHOME="$gb" gpg --list-keys --keyid-format short binome@lab.local 2>/dev/null | grep -E 'pub|uid|sub'
echo
echo "===== 2. Export / import des cles publiques ====="
GNUPGHOME="$ge" gpg --armor --export etudiant@lab.local > etudiant_pub.asc
GNUPGHOME="$gb" gpg --armor --export binome@lab.local   > binome_pub.asc
echo -n "etudiant importe la cle du binome : "; GNUPGHOME="$ge" gpg --import binome_pub.asc 2>&1 | grep -iE 'imported|non modif|unchanged' | head -1
echo -n "binome importe la cle de l etudiant : "; GNUPGHOME="$gb" gpg --import etudiant_pub.asc 2>&1 | grep -iE 'imported|non modif|unchanged' | head -1
echo
echo "===== 3. Etudiant chiffre + signe un message pour le binome ====="
echo "Cle de session a transmettre : 7f3a-labo-2026" > message.txt
GNUPGHOME="$ge" gpg --batch --trust-model always --armor --encrypt --sign -r binome@lab.local -u etudiant@lab.local -o message.txt.asc message.txt 2>/dev/null
echo "message.txt.asc (premieres lignes) :"; head -2 message.txt.asc
echo
echo "===== 4. Binome dechiffre et verifie la signature ====="
GNUPGHOME="$gb" gpg --batch --decrypt message.txt.asc 1>clair.txt 2>verif.txt
grep -iE 'Good signature|Bonne signature|using|chiffrement|encrypted with' verif.txt | sed 's/^gpg: //'
echo "--- contenu dechiffre ---"; cat clair.txt
