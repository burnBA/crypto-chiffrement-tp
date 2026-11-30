#!/usr/bin/env bash
# Bloc 2 (TP8-TP11) : services EN CLAIR sur srv-app (10.10.10.10), réseau isolé du lab uniquement.
# Lancement depuis le PC :  ssh srv-app 'sudo bash -s' < configs/srv-app/bloc2-setup.sh
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

# 1. Compte de test (mot de passe de lab, documenté dans l'énoncé)
id etudiant >/dev/null 2>&1 || useradd -m -s /bin/bash etudiant
echo 'etudiant:Test123!' | chpasswd

# 2. Paquets : Flask (TP8), vsftpd (TP9), telnetd (TP10), Postfix + Dovecot (TP11)
debconf-set-selections <<'D'
postfix postfix/main_mailer_type select Internet Site
postfix postfix/mailname string lab.local
D
apt-get update -q
apt-get install -y -q python3-flask vsftpd inetutils-telnetd openbsd-inetd \
  postfix dovecot-imapd dovecot-pop3d

# 3. TP8 : petite appli Flask sur le port 8000 (formulaire POST + auth Basic)
install -d /opt/tp08
cat > /opt/tp08/app.py <<'PY'
from flask import Flask, request, Response
app = Flask(__name__)
USERS = {"etudiant": "Test123!"}

@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "GET":
        return ('<form method="post"><input name="login"><input name="password" type="password">'
                '<button>OK</button></form>')
    ok = USERS.get(request.form.get("login")) == request.form.get("password")
    return ("Bienvenue " + request.form["login"] + "\n") if ok else ("Echec\n", 401)

@app.route("/basic")
def basic():
    a = request.authorization
    if a and USERS.get(a.username) == a.password:
        return "Zone protegee : bonjour " + a.username + "\n"
    return Response("Authentification requise\n", 401, {"WWW-Authenticate": 'Basic realm="lab"'})

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
PY
cat > /etc/systemd/system/tp08-flask.service <<'U'
[Unit]
Description=TP08 appli Flask HTTP en clair (port 8000)
After=network.target
[Service]
ExecStart=/usr/bin/python3 /opt/tp08/app.py
DynamicUser=yes
Restart=on-failure
[Install]
WantedBy=multi-user.target
U

# 4. TP9 : vsftpd, comptes locaux autorisés en écriture + un fichier à télécharger
sed -i 's/^#\?write_enable=.*/write_enable=YES/' /etc/vsftpd.conf
echo "Fichier de test du TP9 (lab crypto)" > /home/etudiant/rapport.txt
chown etudiant: /home/etudiant/rapport.txt

# 4b. TP10 : telnetd lancé par inetd sur le port 23 (le paquet n'ajoute pas la ligne seul)
grep -q '^telnet' /etc/inetd.conf ||   echo 'telnet stream tcp nowait root /usr/sbin/telnetd telnetd' >> /etc/inetd.conf

# 5. TP9/TP10 : SFTP et SSH par mot de passe, pour etudiant seulement
#    (cloud-init met PasswordAuthentication no ; 10- est lu avant 60-cloudimg)
cat > /etc/ssh/sshd_config.d/10-lab-etudiant.conf <<'S'
Match User etudiant
    PasswordAuthentication yes
S

# 6. TP11 : Postfix livre lab.local en local ; prof@lab.local -> boîte d'etudiant
postconf -e 'myhostname = mail.lab.local' 'mydomain = lab.local' \
  'mydestination = $myhostname, lab.local, srv-app, localhost' \
  'inet_interfaces = all' 'inet_protocols = ipv4' \
  'mynetworks = 127.0.0.0/8 10.10.10.0/24' 'home_mailbox ='
grep -q '^prof:' /etc/aliases || echo 'prof: etudiant' >> /etc/aliases
newaliases
#    Dovecot : autoriser la connexion en clair (sans TLS) pour la démonstration
cat > /etc/dovecot/conf.d/99-lab-clair.conf <<'C'
disable_plaintext_auth = no
auth_mechanisms = plain login
mail_location = mbox:~/mail:INBOX=/var/mail/%u
C

systemctl daemon-reload
systemctl enable --now tp08-flask
systemctl restart vsftpd openbsd-inetd postfix dovecot ssh
sleep 1
ss -ltn | awk 'NR>1{print $4}' | grep -E ':(21|22|23|25|110|143|8000)$' | sort -u
sshd -T -C user=etudiant,host=kali,addr=10.10.10.100 | grep -i '^passwordauthentication'
