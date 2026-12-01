#!/bin/bash
set +e
cd ~/tp-out/bloc5/tp30
echo "RDV post-quantique - labo 2026" > msg.txt
echo "===== 1. ML-DSA-65 : signature post-quantique ====="
openssl genpkey -algorithm ML-DSA-65 -out dsa.key 2>/dev/null && echo "dsa.key genere"
openssl pkey -in dsa.key -pubout -out dsa.pub 2>/dev/null && echo "dsa.pub extrait"
openssl pkeyutl -sign -inkey dsa.key -rawin -in msg.txt -out sig.bin 2>/dev/null && echo "sig.bin produit"
echo -n "Verif message intact  : "; openssl pkeyutl -verify -pubin -inkey dsa.pub -rawin -in msg.txt -sigfile sig.bin 2>&1
cp msg.txt msg_altere.txt; printf "!" >> msg_altere.txt
echo -n "Verif message modifie : "; openssl pkeyutl -verify -pubin -inkey dsa.pub -rawin -in msg_altere.txt -sigfile sig.bin 2>&1

echo "===== 2. ML-KEM-768 : encapsulation de clef ====="
openssl genpkey -algorithm ML-KEM-768 -out kem.key 2>/dev/null && echo "kem.key genere"
openssl pkey -in kem.key -pubout -out kem.pub 2>/dev/null && echo "kem.pub extrait"
# l'emetteur encapsule -> produit un chiffre (ct.bin) + un secret partage (ss_emetteur)
openssl pkeyutl -encap -inkey kem.pub -pubin -out ct.bin -secret ss_emetteur.bin 2>&1
# le destinataire decapsule le chiffre avec sa clef privee -> meme secret
openssl pkeyutl -decap -inkey kem.key -in ct.bin -secret ss_destinataire.bin 2>&1
echo -n "Secret emetteur     : "; xxd -p ss_emetteur.bin 2>/dev/null | tr -d '\n' | head -c 64; echo
echo -n "Secret destinataire : "; xxd -p ss_destinataire.bin 2>/dev/null | tr -d '\n' | head -c 64; echo
if cmp -s ss_emetteur.bin ss_destinataire.bin; then echo "=> les deux secrets sont IDENTIQUES (echange de clef reussi)"; else echo "=> secrets differents (echec)"; fi

echo "===== 3. Comparaison des tailles (octets) ====="
printf "%-34s %6s\n" "Signature RSA-3072"        "$(wc -c < ../tp24/sig.bin 2>/dev/null)"
printf "%-34s %6s\n" "Signature Ed25519"         "$(wc -c < ../tp24/sig_ed.bin 2>/dev/null)"
printf "%-34s %6s\n" "Signature ML-DSA-65 (PQC)" "$(wc -c < sig.bin)"
echo "---"
printf "%-34s %6s\n" "Cle publique ML-KEM-768"   "$(openssl pkey -in kem.key -pubout -outform DER 2>/dev/null | wc -c)"
printf "%-34s %6s\n" "Chiffre ML-KEM-768 (ct)"   "$(wc -c < ct.bin)"
printf "%-34s %6s\n" "Cle publique ML-DSA-65"    "$(openssl pkey -in dsa.key -pubout -outform DER 2>/dev/null | wc -c)"
