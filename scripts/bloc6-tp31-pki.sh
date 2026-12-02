#!/bin/bash
# TP31 - Projet final : emission des certificats par la PKI du TP27 (a lancer sur kali-tp)
# Reutilise la CA racine + intermediaire de ~/tp-out/bloc5/tp27 (le certificat 1000 y est deja revoque).
#   - srv.lab.local  (ECDSA P-256, serverAuth)          -> serveur Nginx de srv-app
#   - etudiant       (ECDSA P-256, clientAuth)          -> client legitime (TLS mutuel)
#   - intrus         (ECDSA P-256, clientAuth, REVOQUE) -> doit etre refuse par le serveur via la CRL
# A lancer UNE fois : chaque execution emet de nouvelles series (1001-1003 lors du rendu du 02/12/2026).
set -e
PKI=~/tp-out/bloc5/tp27
OUT=~/tp-out/bloc6/pki
mkdir -p "$OUT"; cd "$PKI"

# Profils d'extensions supplementaires (le ca.cnf du TP27 ne connait que srv_ext)
cat > tp31-ext.cnf <<'X'
[ srv31 ]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = serverAuth
subjectAltName = DNS:srv.lab.local, IP:10.10.10.10
crlDistributionPoints = URI:http://srv.lab.local/pki/lab-int.crl
[ cli31 ]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = clientAuth
X

emit() { # nom CN profil
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$OUT/$1.key" 2>/dev/null
  openssl req -new -key "$OUT/$1.key" -out "$OUT/$1.csr" -subj "/C=FR/O=Lab/CN=$2" 2>/dev/null
  openssl ca -config ca.cnf -batch -extfile tp31-ext.cnf -extensions "$3" \
    -in "$OUT/$1.csr" -out "$OUT/$1.crt" 2>/dev/null
  openssl x509 -in "$OUT/$1.crt" -noout -subject -issuer -serial -ext extendedKeyUsage | tr '\n' ' '; echo
}

echo "===== 1. Emission par la CA intermediaire ====="
emit srv srv.lab.local srv31
emit etudiant etudiant cli31
emit intrus intrus cli31

echo "===== 2. Revocation du certificat 'intrus' + nouvelle CRL ====="
openssl ca -config ca.cnf -revoke "$OUT/intrus.crt" -crl_reason keyCompromise 2>&1 | grep -i revok || true
openssl ca -config ca.cnf -gencrl -out crl.pem 2>/dev/null
cp crl.pem "$OUT/lab-int.crl"
openssl crl -in crl.pem -noout -text | grep -E "Serial Number|Reason" -A0

# Nginx (ssl_crl) verifie la revocation a TOUS les niveaux : il faut aussi une CRL de la racine
mkdir -p rootdb; touch rootdb/index.txt; [ -f rootdb/crlnumber ] || echo 1000 > rootdb/crlnumber
cat > root-crl.cnf <<'X'
[ ca ]
default_ca = R
[ R ]
database = ./rootdb/index.txt
crlnumber = ./rootdb/crlnumber
certificate = ./root.crt
private_key = ./root.key
default_md = sha256
default_crl_days = 30
X
openssl ca -config root-crl.cnf -gencrl -out "$OUT/lab-root.crl" 2>/dev/null
cat "$OUT/lab-int.crl" "$OUT/lab-root.crl" > "$OUT/lab-crls.pem"
echo "CRL racine (vide) : $(openssl crl -in "$OUT/lab-root.crl" -noout -issuer)"

echo "===== 3. Fichiers a deployer ====="
cat "$OUT/srv.crt" int.crt > "$OUT/srv-fullchain.pem"     # chaine envoyee par le serveur
cat int.crt root.crt > "$OUT/lab-chain.pem"               # CA de confiance (int + racine)
cp root.crt "$OUT/lab-root.pem"
echo -n "verify srv      : "; openssl verify -CAfile root.crt -untrusted int.crt "$OUT/srv.crt"
echo -n "verify etudiant : "; openssl verify -CAfile root.crt -untrusted int.crt "$OUT/etudiant.crt"
echo -n "verify intrus + CRL : "; openssl verify -crl_check -CRLfile crl.pem -CAfile root.crt -untrusted int.crt "$OUT/intrus.crt" 2>&1 | grep -m1 error
echo "--- index.txt ---"; cat int/index.txt
