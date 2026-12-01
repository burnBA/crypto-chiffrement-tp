#!/usr/bin/env bash
# Bloc 3 (TP12-TP14) : PKI du lab + Nginx en HTTPS sur srv-app (10.10.10.10).
# Lancement depuis le PC :  ssh srv-app 'sudo bash -s' < configs/srv-app/bloc3-setup.sh
# Les services en clair du bloc 2 (port 80, Flask :8000, FTP, Telnet, mail) restent actifs pour comparer.
#   443  : TLS 1.2 et 1.3, suites par défaut           (TP12, TP13)
#   8443 : TLS 1.2, échange de clés RSA pur            (TP14, AES256-GCM-SHA384)
#   9443 : TLS 1.2, échange de clés ECDHE (éphémère)   (TP14, ECDHE-RSA-AES256-GCM-SHA384)
set -euo pipefail
PKI=/etc/lab-pki
install -d -m 755 $PKI

# 1. Autorité de certification du lab (auto-signée, 10 ans)
if [[ ! -f $PKI/lab-ca.pem ]]; then
  openssl genrsa -out $PKI/lab-ca.key 3072
  openssl req -x509 -new -key $PKI/lab-ca.key -sha256 -days 3650 -out $PKI/lab-ca.pem \
    -subj "/C=CH/O=Lab Crypto/CN=Lab Crypto Root CA" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign"
fi

# 2. Certificat serveur srv.lab.local signé par la CA (clé RSA : nécessaire pour la démo RSA du TP14)
if [[ ! -f $PKI/srv.pem ]]; then
  openssl genrsa -out $PKI/srv.key 2048
  openssl req -new -key $PKI/srv.key -out $PKI/srv.csr -subj "/C=CH/O=Lab Crypto/CN=srv.lab.local"
  cat > $PKI/srv.ext <<'E'
basicConstraints=CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=DNS:srv.lab.local,DNS:srv-app.lab.local,IP:10.10.10.10
E
  openssl x509 -req -in $PKI/srv.csr -CA $PKI/lab-ca.pem -CAkey $PKI/lab-ca.key -CAcreateserial \
    -days 825 -sha256 -extfile $PKI/srv.ext -out $PKI/srv.pem
fi
chmod 600 $PKI/*.key
install -m 644 $PKI/lab-ca.pem /usr/local/share/ca-certificates/lab-ca.crt
update-ca-certificates >/dev/null

# 3. Contenu HTTPS : une page + /login relayé vers l'appli Flask du TP8 (même formulaire, mais chiffré)
install -d /var/www/tls
cat > /var/www/tls/index.html <<'H'
<h1>srv.lab.local en HTTPS</h1>
<p>Page servie par Nginx avec un certificat signé par la CA du lab.</p>
H
cat > /var/www/tls/secret.txt <<'H'
Donnees confidentielles du TP13 : code d'acces 4242
H

cat > /etc/nginx/sites-available/lab-tls <<'N'
# TP12/TP13 : HTTPS « normal », TLS 1.2 et 1.3
server {
    listen 443 ssl;
    server_name srv.lab.local srv-app.lab.local;
    ssl_certificate     /etc/lab-pki/srv.pem;
    ssl_certificate_key /etc/lab-pki/srv.key;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_session_tickets off;
    root /var/www/tls;
    location /login { proxy_pass http://127.0.0.1:8000; }
}
# TP14 : TLS 1.2, échange de clés RSA (pas de Forward Secrecy)
server {
    listen 8443 ssl;
    server_name srv.lab.local;
    ssl_certificate     /etc/lab-pki/srv.pem;
    ssl_certificate_key /etc/lab-pki/srv.key;
    ssl_protocols TLSv1.2;
    ssl_ciphers AES256-GCM-SHA384;
    ssl_session_tickets off;
    root /var/www/tls;
    location /login { proxy_pass http://127.0.0.1:8000; }
}
# TP14 : TLS 1.2, échange de clés ECDHE (Forward Secrecy)
server {
    listen 9443 ssl;
    server_name srv.lab.local;
    ssl_certificate     /etc/lab-pki/srv.pem;
    ssl_certificate_key /etc/lab-pki/srv.key;
    ssl_protocols TLSv1.2;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA384;
    ssl_session_tickets off;
    root /var/www/tls;
    location /login { proxy_pass http://127.0.0.1:8000; }
}
N
ln -sf /etc/nginx/sites-available/lab-tls /etc/nginx/sites-enabled/lab-tls
nginx -t
systemctl reload nginx
sleep 1
ss -ltn | awk 'NR>1{print $4}' | grep -E ':(80|443|8443|9443)$' | sort -u
openssl x509 -in $PKI/srv.pem -noout -subject -issuer -ext subjectAltName
