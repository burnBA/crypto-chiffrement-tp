#!/usr/bin/env python3
"""TP31 - API de messagerie du projet final (derriere Nginx TLS 1.3 + TLS mutuel).
Ecoute en clair sur 127.0.0.1:8031 uniquement : seul Nginx (qui termine TLS) peut la joindre.
L'identite de l'appelant vient du certificat client verifie par Nginx (en-tete X-Client-DN)."""
from datetime import datetime, timezone
from flask import Flask, jsonify, request, abort

app = Flask(__name__)
MESSAGES = []
SECRET = {"coffre": "code d'ouverture du coffre : 7319", "projet": "TP31"}


def client_cn():
    if request.headers.get("X-Client-Verify") != "SUCCESS":
        abort(403)
    dn = request.headers.get("X-Client-DN", "")
    return next((p[3:] for p in dn.split(",") if p.startswith("CN=")), "?")


@app.get("/api/whoami")
def whoami():
    return jsonify(cn=client_cn(), dn=request.headers.get("X-Client-DN"),
                   serial=request.headers.get("X-Client-Serial"),
                   tls=request.headers.get("X-TLS-Proto"), cipher=request.headers.get("X-TLS-Cipher"))


@app.get("/api/messages")
def lister():
    client_cn()
    return jsonify(MESSAGES)


@app.post("/api/messages")
def envoyer():
    auteur = client_cn()
    data = request.get_json(force=True)
    msg = {"id": len(MESSAGES) + 1, "de": auteur, "a": data.get("a"), "texte": data.get("texte"),
           "date": datetime.now(timezone.utc).isoformat(timespec="seconds")}
    MESSAGES.append(msg)
    return jsonify(msg), 201


@app.get("/api/secret")
def secret():
    client_cn()
    return jsonify(SECRET)


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=8031)
