#!/bin/bash
set +e
cd ~/tp-out/bloc5/tp28
# nettoyage d un run precedent
sudo cryptsetup close labvol 2>/dev/null; sudo umount /mnt/labvol 2>/dev/null
rm -f disk.img
PASS='Labo2026!'
echo "===== 1. Creation d un conteneur-disque de 128 Mo (fichier, PAS le disque systeme) ====="
dd if=/dev/zero of=disk.img bs=1M count=128 status=none && ls -lh disk.img | awk '{print $5, $9}'
echo "===== 2. luksFormat (AES-XTS) ====="
printf '%s' "$PASS" | sudo cryptsetup luksFormat --batch-mode --type luks2 disk.img --key-file=- && echo "formate en LUKS2"
echo "===== 3. Ouverture -> /dev/mapper/labvol ====="
printf '%s' "$PASS" | sudo cryptsetup open disk.img labvol --key-file=- && ls -l /dev/mapper/labvol
echo "===== 4. Systeme de fichiers + montage + ecriture ====="
sudo mkfs.ext4 -q /dev/mapper/labvol && echo "ext4 cree"
sudo mkdir -p /mnt/labvol && sudo mount /dev/mapper/labvol /mnt/labvol && echo "monte sur /mnt/labvol"
echo "SECRET_LABO_CRYPTO_2026 : donnee confidentielle du TP28" | sudo tee /mnt/labvol/secret.txt >/dev/null
echo "contenu ecrit :"; sudo cat /mnt/labvol/secret.txt
echo "===== 5. luksDump (cipher + slots) ====="
sudo cryptsetup luksDump disk.img | grep -iE "Version|Cipher:|Cipher key|cipher:|Keyslots:|  0: luks2|PBKDF:|AF stripes|Argon" | head -12
echo "===== 6. Fermeture et preuve que le fichier brut est illisible ====="
sudo umount /mnt/labvol && sudo cryptsetup close labvol && echo "ferme"
echo -n "Recherche du mot SECRET_LABO dans le fichier chiffre brut : "
if grep -a -c "SECRET_LABO_CRYPTO" disk.img >/dev/null; then echo "TROUVE (anormal)"; else echo "introuvable (donnees chiffrees)"; fi
echo -n "Entropie / type du fichier : "; file disk.img
echo "===== 7. Sans la phrase, l ouverture echoue ====="
printf '%s' "mauvais-mdp" | sudo cryptsetup open disk.img labvol --key-file=- 2>&1 | head -1
echo "(avec la bonne phrase, l acces revient a l identique)"
