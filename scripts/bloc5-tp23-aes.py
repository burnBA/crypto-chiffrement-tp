import struct, subprocess, os
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

raw = open("pingouin.bmp","rb").read()
off = struct.unpack("<I", raw[10:14])[0]   # bfOffBits
header, body = raw[:off], raw[off:]
# padding au multiple de 16 (taille de bloc AES) pour ECB/CBC bruts
pad = (-len(body)) % 16
body_p = body + b"\x00"*pad

key = bytes.fromhex("00112233445566778899aabbccddeeff")  # AES-128
iv  = bytes.fromhex("0f0e0d0c0b0a09080706050403020100")

# ECB : chaque bloc de 16 octets chiffre independamment -> motifs identiques conserves
ecb = Cipher(algorithms.AES(key), modes.ECB()).encryptor()
ct_ecb = ecb.update(body_p) + ecb.finalize()
open("ecb_visible.bmp","wb").write(header + ct_ecb[:len(body)])

# CBC : chaque bloc depend du precedent (chainage) -> bruit
cbc = Cipher(algorithms.AES(key), modes.CBC(iv)).encryptor()
ct_cbc = cbc.update(body_p) + cbc.finalize()
open("cbc_visible.bmp","wb").write(header + ct_cbc[:len(body)])

# GCM : flux + authentification
aes = AESGCM(key)
nonce = bytes.fromhex("000102030405060708090a0b")
ct_gcm = aes.encrypt(nonce, body, None)           # ct || tag(16)
tag = ct_gcm[-16:]
open("gcm_visible.bmp","wb").write(header + ct_gcm[:len(body)])
print("ECB : blocs identiques en clair ->", 
      "OUI motifs conserves" if ct_ecb[:16]==ct_ecb[16:32] and body_p[:16]==body_p[16:32] else "(zones unies visibles)")
print("Tag d'authentification GCM :", tag.hex())

# Demonstration de l'authentification GCM : on altere 1 octet du chiffre
falsifie = bytearray(ct_gcm); falsifie[100] ^= 0x01
try:
    aes.decrypt(nonce, bytes(falsifie), None)
    print("GCM dechiffrement du message altere : ACCEPTE (anormal)")
except Exception as e:
    print("GCM dechiffrement du message altere : REJETE ->", type(e).__name__)
# dechiffrement du message intact : OK
back = aes.decrypt(nonce, ct_gcm, None)
print("GCM dechiffrement du message intact :", "OK" if back==body else "ECHEC")
