#!/bin/bash
# TP31 - Projet final : serveur Nginx TLS 1.3 uniquement + TLS mutuel + CRL (a lancer sur srv-app avec sudo)
# Prerequis : /tmp/tp31/ contient srv-fullchain.pem srv.key lab-chain.pem lab-crls.pem lab-int.crl tp31-api.py
set -e
D=/etc/lab-pki/tp31
install -d -m 755 $D
install -m 644 /tmp/tp31/srv-fullchain.pem /tmp/tp31/lab-chain.pem /tmp/tp31/lab-crls.pem $D/
install -m 600 /tmp/tp31/srv.key $D/
# CRL publiee en HTTP (point de distribution inscrit dans les certificats)
install -d -m 755 /var/www/html/pki && install -m 644 /tmp/tp31/lab-int.crl /var/www/html/pki/

# API Flask (localhost uniquement)
install -m 755 /tmp/tp31/tp31-api.py /opt/tp31-api.py
cat > /etc/systemd/system/tp31-api.service <<'X'
[Unit]
Description=TP31 API messagerie (derriere Nginx mTLS)
After=network.target
[Service]
User=www-data
ExecStart=/usr/bin/python3 /opt/tp31-api.py
Restart=on-failure
[Install]
WantedBy=multi-user.target
X
systemctl daemon-reload; systemctl enable --now tp31-api; systemctl restart tp31-api

cat > /etc/nginx/sites-available/tp31 <<'X'
# TP31 : TLS 1.3 UNIQUEMENT, certificat emis par la CA intermediaire du TP27, client authentifie par certificat
server {
    listen 4443 ssl;
    server_name srv.lab.local;

    ssl_certificate        /etc/lab-pki/tp31/srv-fullchain.pem;   # srv.lab.local + CA intermediaire
    ssl_certificate_key    /etc/lab-pki/tp31/srv.key;             # ECDSA P-256
    ssl_protocols          TLSv1.3;                               # TLS 1.2 et inferieurs refuses
    ssl_conf_command       Ciphersuites TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_128_GCM_SHA256;
    ssl_session_tickets    off;                                   # pas de ticket de reprise...
    ssl_conf_command       NumTickets 0;                          # ...ni en TLS 1.3 (PFS stricte)

    ssl_client_certificate /etc/lab-pki/tp31/lab-chain.pem;       # CA acceptees pour les clients
    ssl_verify_client      on;                                    # TLS mutuel obligatoire
    ssl_verify_depth       2;
    ssl_crl                /etc/lab-pki/tp31/lab-crls.pem;        # certificats revoques refuses

    add_header Strict-Transport-Security "max-age=63072000" always;

    location / {
        default_type text/plain;
        return 200 "TP31 messagerie securisee - bonjour $ssl_client_s_dn\n";
    }
    location /api/ {
        proxy_pass http://127.0.0.1:8031;
        proxy_set_header X-Client-Verify $ssl_client_verify;
        proxy_set_header X-Client-DN     $ssl_client_s_dn;
        proxy_set_header X-Client-Serial $ssl_client_serial;
        proxy_set_header X-TLS-Proto     $ssl_protocol;
        proxy_set_header X-TLS-Cipher    $ssl_cipher;
    }
}
X
ln -sf /etc/nginx/sites-available/tp31 /etc/nginx/sites-enabled/tp31
nginx -t && systemctl reload nginx
ss -ltnp | grep -E ':(4443|8031) '
