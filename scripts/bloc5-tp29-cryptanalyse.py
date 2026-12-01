from sympy import nextprime, integer_nthroot, isprime
from math import isqrt
import random, time

print("===== A. Clef RSA-512 FAIBLE (primes trop proches) -> attaque de Fermat =====")
random.seed(2026)
base = random.getrandbits(256) | (1<<255) | 1
p = nextprime(base)
q = nextprime(p + 2)          # q tres proche de p : FAIBLESSE
n = p*q; e = 65537
print(f"n ({n.bit_length()} bits) = {n}")
print(f"ecart |p-q| = {abs(p-q)}  (une bonne clef aurait un ecart ENORME, ~2^256)")

# message chiffre par l'attaquant-cible
m = int.from_bytes(b"CLEF-AES-7f3a", "big")
c = pow(m, e, n)
print(f"message chiffre c = {c}")

print("\n--- Attaque de Fermat (equivalent de: RsaCtfTool --attack fermat) ---")
t = time.perf_counter()
a = isqrt(n)
if a*a < n: a += 1
while True:
    b2 = a*a - n
    b, exact = integer_nthroot(b2, 2)
    if exact: break
    a += 1
pf, qf = a-b, a+b
dt = time.perf_counter() - t
print(f"p = {pf}")
print(f"q = {qf}")
print(f"factorisation reussie en {dt*1000:.1f} ms  (verif n==p*q : {pf*qf==n})")

phi = (pf-1)*(qf-1); d = pow(e, -1, phi)
rec = pow(c, d, n)
rec_bytes = rec.to_bytes((rec.bit_length()+7)//8, "big")
print(f"clef privee d reconstruite -> message dechiffre : {rec_bytes!r}  (OK : {rec_bytes==b'CLEF-AES-7f3a'})")

print("\n===== B. Petit exposant (e=3) SANS remplissage -> racine cubique =====")
# trois grands primes aleatoires -> n solide, mais e=3 et message court sans padding
p2 = nextprime(random.getrandbits(512)); q2 = nextprime(random.getrandbits(512))
n2 = p2*q2; e2 = 3
msg = int.from_bytes(b"oui", "big")        # message tres court
c2 = pow(msg, e2, n2)
print(f"n2 = {n2.bit_length()} bits, e=3, message court 'oui'")
print(f"comme message^3 < n2 ({ (msg**3 < n2) }), il n'y a AUCUNE reduction modulaire :")
r, exact = integer_nthroot(c2, 3)
print(f"racine cubique entiere de c = {r.to_bytes((r.bit_length()+7)//8,'big')!r}  (exact : {exact}) -> message retrouve SANS la clef privee")

print("\n===== Mitigations =====")
print("- Modules >= 2048 bits ET primes tires independamment (ecart enorme) : Fermat inapplicable.")
print("- Remplissage OAEP : rend le message plein-bloc et aleatoire -> l'attaque racine cubique disparait.")
