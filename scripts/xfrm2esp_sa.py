#!/usr/bin/env python3
"""xfrm2esp_sa.py : transforme la sortie de `ip xfrm state` en fichier esp_sa pour Wireshark.
Usage : python3 xfrm2esp_sa.py etat1.txt [etat2.txt ...] > ~/.config/wireshark/esp_sa
Gère AES-CBC + HMAC-SHA-256 (profil « avant ») et AES-GCM RFC 4106 (profil « durci », clé = 32 o + sel 4 o).
Lab uniquement : ces fichiers contiennent les clés de session ESP en clair."""
import re, sys

sas = {}
for fichier in sys.argv[1:]:
    for bloc in re.split(r'\n(?=src )', open(fichier, encoding='utf-8').read()):
        m = re.search(r'src (\S+) dst (\S+)\s+proto esp spi (0x[0-9a-f]+)', bloc)
        if not m:
            continue
        src, dst, spi = m.groups()
        if (g := re.search(r'aead rfc4106\(gcm\(aes\)\) (0x[0-9a-f]+) 128', bloc)):
            ligne = ['AES-GCM with 16 octet ICV [RFC4106]', g[1], 'NULL', '']
        else:
            e = re.search(r'enc cbc\(aes\) (0x[0-9a-f]+)', bloc)
            a = re.search(r'auth-trunc hmac\(sha256\) (0x[0-9a-f]+) 128', bloc)
            ligne = ['AES-CBC [RFC3602]', e[1], 'HMAC-SHA-256-128 [RFC4868]', a[1]]
        sas[spi] = ['IPv4', src, dst, spi] + ligne
for sa in sas.values():
    print(','.join(f'"{c}"' for c in sa))
