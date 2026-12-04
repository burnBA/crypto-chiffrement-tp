#!/usr/bin/env python3
"""hackmd-push.py : publie les rapports de TP sur HackMD via l'API v1.

Le token est lu dans la variable d'environnement HACKMD_TOKEN (jamais en argument,
jamais dans le dépôt).

  hackmd-push.py me                  vérifie le token (affiche le compte)
  hackmd-push.py list                liste les notes
  hackmd-push.py push TP14           publie rapports/TP14.md (crée ou met à jour la note)
  hackmd-push.py push SOMMAIRE       publie rapports/SOMMAIRE.md (note sommaire de tous les TP)

Images : l'API HackMD v1 n'expose pas d'upload d'image. Les liens locaux du rapport
(captures/TP14/xxx.png) sont donc réécrits vers l'URL brute GitHub du dépôt
(variable IMG_BASE_URL, défaut : raw.githubusercontent.com/burnBA/crypto-chiffrement-tp/main).
Il faut donc faire un `git push` des captures avant `hackmd-push.py push`.
La correspondance TP -> id de note est gardée dans ~/.config/hackmd/notes.json.
"""
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

API = "https://api.hackmd.io/v1"
REPO = Path(os.environ.get("TP_REPO", Path(__file__).resolve().parent.parent))
IMG_BASE = os.environ.get(
    "IMG_BASE_URL",
    "https://raw.githubusercontent.com/burnBA/crypto-chiffrement-tp/main",
).rstrip("/")
BLOB_BASE = os.environ.get(
    "BLOB_BASE_URL", "https://github.com/burnBA/crypto-chiffrement-tp/blob/main"
).rstrip("/")
MAP_FILE = Path.home() / ".config" / "hackmd" / "notes.json"


def api(method, path, body=None):
    token = os.environ.get("HACKMD_TOKEN")
    if not token:
        sys.exit("HACKMD_TOKEN absent : source ~/.config/hackmd/env")
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(API + path, data=data, method=method)
    req.add_header("Authorization", f"Bearer {token}")
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        sys.exit(f"HackMD {method} {path} -> HTTP {e.code} : {e.read().decode(errors='replace')[:300]}")


def load_map():
    return json.loads(MAP_FILE.read_text()) if MAP_FILE.exists() else {}


def rewrite_images(md):
    # ![alt](captures/TP14/x.png) ou ](../captures/...) -> URL brute GitHub
    md = re.sub(
        r"(!\[[^\]]*\]\()(?:\.\./|\./)?(captures/[^)\s]+)\)",
        lambda m: f"{m.group(1)}{IMG_BASE}/{m.group(2)})",
        md,
    )
    # autres liens relatifs du dépôt (pcap, configs, scripts) -> page GitHub
    return re.sub(
        r"(\]\()(?:\.\./|\./)((?:pcap|configs|scripts|docs|rapports)/[^)\s]+)\)",
        lambda m: f"{m.group(1)}{BLOB_BASE}/{m.group(2)})",
        md,
    )


def push(tp):
    if tp.isdigit():
        tp = f"TP{int(tp):02d}"
    else:
        tp = tp.upper()  # TP14, TP16-DEMO, SOMMAIRE...
    src = REPO / "rapports" / f"{tp}.md"
    if not src.exists():
        sys.exit(f"Rapport introuvable : {src}")
    content = rewrite_images(src.read_text(encoding="utf-8"))
    notes = load_map()
    if tp in notes:
        api("PATCH", f"/notes/{notes[tp]}", {"content": content})
        note_id = notes[tp]
        print(f"{tp} mis à jour")
    else:
        note = api("POST", "/notes", {
            "content": content,
            "readPermission": "owner",
            "writePermission": "owner",
            "commentPermission": "disabled",
        })
        note_id = note["id"]
        notes[tp] = note_id
        MAP_FILE.write_text(json.dumps(notes, indent=2, sort_keys=True))
        print(f"{tp} créé")
    print(f"https://hackmd.io/{note_id}")


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd = sys.argv[1]
    if cmd == "me":
        me = api("GET", "/me")
        print(me.get("name"), me.get("userPath"))
    elif cmd == "list":
        for n in api("GET", "/notes"):
            print(n["id"], n.get("title"))
    elif cmd == "push" and len(sys.argv) == 3:
        push(sys.argv[2])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
