#!/bin/bash
# TP24 - RSA et ECC : generation, chiffrement OAEP, signature, Ed25519
echo "RDV crypto labo 2026 - message secret." > msg.txt
# RSA-3072
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out rsa.key
openssl pkey -in rsa.key -pubout -out rsa.pub
openssl pkeyutl -encrypt -pubin -inkey rsa.pub -in msg.txt -out msg.enc -pkeyopt rsa_padding_mode:oaep
openssl pkeyutl -decrypt -inkey rsa.key -in msg.enc -pkeyopt rsa_padding_mode:oaep
openssl dgst -sha256 -sign rsa.key -out sig.bin msg.txt
openssl dgst -sha256 -verify rsa.pub -signature sig.bin msg.txt    # Verified OK
# Ed25519
openssl genpkey -algorithm ED25519 -out ed.key
openssl pkey -in ed.key -pubout -out ed.pub
openssl pkeyutl -sign   -inkey ed.key -rawin -in msg.txt -out sig_ed.bin
openssl pkeyutl -verify -pubin -inkey ed.pub -rawin -in msg.txt -sigfile sig_ed.bin
