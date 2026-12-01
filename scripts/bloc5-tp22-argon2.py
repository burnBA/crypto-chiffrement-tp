from argon2 import PasswordHasher
import time
ph = PasswordHasher(time_cost=3, memory_cost=65536, parallelism=4)  # 64 MiB, t=3, p=4, Argon2id
h = ph.hash("Labo2026!")
print("Hash Argon2id (format PHC) :")
print(h)
t = time.perf_counter(); ph.hash("test"); dt = time.perf_counter() - t
print()
print(f"Temps pour 1 hash Argon2id (64 MiB, t=3, p=4) : {dt*1000:.0f} ms")
print(f"=> debit ~ {1/dt:.1f} candidats/seconde")
open("argon2.hash", "w").write(h)
