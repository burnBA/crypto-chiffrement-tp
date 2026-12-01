#!/bin/bash
# TP21 - Fonctions de hachage : effet avalanche + collision MD5
set -e

# --- Effet avalanche : un caractere change -> ~moitie des bits de l'empreinte ---
echo -n "abc" | sha256sum
echo -n "abd" | sha256sum
echo -n "abc" | md5sum
python3 - <<'PY'
import hashlib
h1=hashlib.sha256(b"abc").digest(); h2=hashlib.sha256(b"abd").digest()
diff=sum(bin(a^b).count("1") for a,b in zip(h1,h2))
print(f"bits differents : {diff} / 256  ({100*diff/256:.1f} %)")
PY

# --- Collision MD5 : paire canonique Wang & Yu 2004 / Marc Stevens (128 octets) ---
cat > m1.hex <<'EOF'
d131dd02c5e6eec4693d9a0698aff95c2fcab58712467eab4004583eb8fb7f89
55ad340609f4b30283e488832571415a085125e8f7cdc99fd91dbdf280373c5b
d8823e3156348f5bae6dacd436c919c6dd53e2b487da03fd02396306d248cda0
e99f33420f577ee8ce54b67080a80d1ec69821bcb6a8839396f9652b6ff72a70
EOF
cat > m2.hex <<'EOF'
d131dd02c5e6eec4693d9a0698aff95c2fcab50712467eab4004583eb8fb7f89
55ad340609f4b30283e4888325f1415a085125e8f7cdc99fd91dbd7280373c5b
d8823e3156348f5bae6dacd436c919c6dd53e23487da03fd02396306d248cda0
e99f33420f577ee8ce54b67080280d1ec69821bcb6a8839396f965ab6ff72a70
EOF
tr -d '\n' < m1.hex | xxd -r -p > fichier_A.bin
tr -d '\n' < m2.hex | xxd -r -p > fichier_B.bin

md5sum    fichier_A.bin fichier_B.bin   # IDENTIQUE : 79054025255fb1a26e4bc422aef54eb4
sha256sum fichier_A.bin fichier_B.bin   # DIFFERENT
cmp       fichier_A.bin fichier_B.bin || true   # differ: byte 20
