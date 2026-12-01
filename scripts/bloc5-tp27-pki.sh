#!/bin/bash
set +e
cd ~/tp-out/bloc5/tp27
rm -rf * 2>/dev/null
mkdir -p int/newcerts; touch int/index.txt; echo 1000 > int/serial; echo 1000 > int/crlnumber

echo "===== 1. CA racine (auto-signee, RSA-4096, 10 ans) ====="
openssl req -x509 -newkey rsa:4096 -keyout root.key -out root.crt -days 3650 \
  -subj "/C=FR/O=Lab/CN=Lab Root CA" -nodes 2>/dev/null
openssl x509 -in root.crt -noout -subject -issuer

echo "===== 2. CA intermediaire (signee par la racine) ====="
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out int.key 2>/dev/null
openssl req -new -key int.key -out int.csr -subj "/C=FR/O=Lab/CN=Lab Intermediate CA" 2>/dev/null
cat > v3ca.ext <<X
basicConstraints = critical, CA:true, pathlen:0
keyUsage = critical, keyCertSign, cRLSign
X
openssl x509 -req -in int.csr -CA root.crt -CAkey root.key -CAcreateserial \
  -out int.crt -days 1825 -extfile v3ca.ext 2>/dev/null
openssl x509 -in int.crt -noout -subject -issuer
echo -n "basicConstraints : "; openssl x509 -in int.crt -noout -ext basicConstraints

echo "===== 3. Config CA intermediaire (pour emission + revocation) ====="
cat > ca.cnf <<X
[ ca ]
default_ca = CA_int
[ CA_int ]
dir = ./int
database = \$dir/index.txt
new_certs_dir = \$dir/newcerts
serial = \$dir/serial
crlnumber = \$dir/crlnumber
certificate = ./int.crt
private_key = ./int.key
default_md = sha256
default_days = 365
default_crl_days = 30
policy = pol
x509_extensions = srv_ext
[ pol ]
CN = supplied
O = optional
C = optional
[ srv_ext ]
basicConstraints = CA:false
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = DNS:srv.lab.local
X

echo "===== 4. Certificat serveur srv.lab.local (emis par l intermediaire) ====="
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out srv.key 2>/dev/null
openssl req -new -key srv.key -out srv.csr -subj "/C=FR/O=Lab/CN=srv.lab.local" 2>/dev/null
openssl ca -config ca.cnf -batch -in srv.csr -out srv.crt 2>/dev/null
openssl x509 -in srv.crt -noout -subject -issuer -serial

echo "===== 5. Verification de la chaine ====="
echo -n "openssl verify : "; openssl verify -CAfile root.crt -untrusted int.crt srv.crt

echo "===== 6. Revocation + CRL ====="
openssl ca -config ca.cnf -revoke srv.crt 2>&1 | grep -iE "Revoking|Data Base|revoked" | head -2
openssl ca -config ca.cnf -gencrl -out crl.pem 2>/dev/null
echo "--- CRL : certificats revoques ---"
openssl crl -in crl.pem -noout -text | grep -A2 "Revoked Certificates:" | head -4
echo -n "Serie du certificat serveur : "; openssl x509 -in srv.crt -noout -serial
echo -n "Serie listee dans la CRL    : "; openssl crl -in crl.pem -noout -text | grep -A1 "Serial Number" | head -2 | tail -1 | tr -d ' '
echo "--- index.txt (R = revoque) ---"; cat int/index.txt
