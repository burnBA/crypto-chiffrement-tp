#!/usr/bin/env python3
"""TP31 - Client de la messagerie securisee (a lancer sur kali-tp).
TLS 1.3 uniquement, verification de la chaine jusqu'a la racine du TP27, controle de la CRL,
authentification par certificat client. Les secrets de session sont ecrits dans $SSLKEYLOGFILE.

Usage : bloc6-tp31-client.py [etudiant|intrus|sans-cert|tls12|srv-revoque]
  srv-revoque : se connecte a un faux serveur local (127.0.0.1:4444) qui presente l'ANCIEN
                certificat srv.lab.local (serie 1000, revoque au TP27) -> le client doit refuser."""
import http.client, json, os, socket, ssl, sys

HOTE, PORT = "srv.lab.local", 4443
PKI = os.path.expanduser("~/tp-out/bloc6/pki")


def contexte(identite, tls12=False):
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)          # check_hostname + CERT_REQUIRED par defaut
    if tls12:
        ctx.minimum_version = ctx.maximum_version = ssl.TLSVersion.TLSv1_2
    else:
        ctx.minimum_version = ssl.TLSVersion.TLSv1_3
    ctx.load_verify_locations(f"{PKI}/lab-root.pem")        # seule ancre de confiance : la racine du TP27
    ctx.load_verify_locations(f"{PKI}/lab-int.crl")         # CRL de la CA intermediaire
    ctx.verify_flags |= ssl.VERIFY_CRL_CHECK_LEAF           # refuse un certificat serveur revoque
    if identite in ("etudiant", "intrus"):
        ctx.load_cert_chain(f"{PKI}/{identite}.crt", f"{PKI}/{identite}.key")
    if os.environ.get("SSLKEYLOGFILE"):
        ctx.keylog_filename = os.environ["SSLKEYLOGFILE"]  # export des secrets pour Wireshark
    return ctx


def appel(conn, methode, chemin, corps=None):
    entetes = {"Content-Type": "application/json"} if corps else {}
    conn.request(methode, chemin, body=json.dumps(corps) if corps else None, headers=entetes)
    r = conn.getresponse()
    texte = r.read().decode()
    if r.status >= 400:                                     # page d'erreur Nginx : on ne garde que le titre
        titre = texte.split("<title>")[1].split("</title>")[0] if "<title>" in texte else texte
        raise PermissionError(f"HTTP {titre}")
    print(f"  {methode} {chemin} -> {r.status} {texte.strip()}")
    return texte


def main():
    identite = sys.argv[1] if len(sys.argv) > 1 else "etudiant"
    ctx = contexte(identite, tls12=(identite == "tls12"))
    if identite == "srv-revoque":
        try:
            ctx.wrap_socket(socket.create_connection(("127.0.0.1", 4444), timeout=5), server_hostname=HOTE)
            print(f"[{identite}] ACCEPTE (anormal)")
        except ssl.SSLError as e:
            print(f"[{identite}] REFUS : {type(e).__name__}: {e}")
        return
    conn = http.client.HTTPSConnection(HOTE, PORT, context=ctx, timeout=5)
    try:
        conn.connect()
        s = conn.sock
        cert = s.getpeercert()
        print(f"[{identite}] {s.version()} {s.cipher()[0]} | serveur : "
              f"{dict(x[0] for x in cert['subject'])['commonName']} emis par "
              f"{dict(x[0] for x in cert['issuer'])['commonName']} (serie {cert['serialNumber']})")
        appel(conn, "GET", "/api/whoami")
        appel(conn, "POST", "/api/messages", {"a": "prof", "texte": "Rendu du projet final TP31, mot de passe labo Test123!"})
        appel(conn, "GET", "/api/messages")
        appel(conn, "GET", "/api/secret")
    except (ssl.SSLError, PermissionError, ConnectionError, socket.error, http.client.HTTPException) as e:
        print(f"[{identite}] REFUS : {type(e).__name__}: {e}")
    finally:
        conn.close()


if __name__ == "__main__":
    main()
