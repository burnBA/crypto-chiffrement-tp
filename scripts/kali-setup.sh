#!/usr/bin/env bash
# kali-setup.sh : prépare kali-tp (VM 501) après le premier démarrage.
# A lancer en tant que kali (pas root) : bash ~/crypto-chiffrement-tp/scripts/kali-setup.sh
set -euo pipefail
REPO="$HOME/crypto-chiffrement-tp"

echo "[1/4] Paquets (scrot, zenity, agent QEMU, SSH)"
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq scrot zenity libnotify-bin qemu-guest-agent openssh-server python3
sudo systemctl enable --now ssh
sudo systemctl start qemu-guest-agent || true

echo "[2/4] Clé SSH tp-ensa-bruno (accès depuis le PC via jarvis)"
mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
grep -qf "$REPO/configs/keys/tp-ensa-bruno.pub" "$HOME/.ssh/authorized_keys" 2>/dev/null \
  || cat "$REPO/configs/keys/tp-ensa-bruno.pub" >> "$HOME/.ssh/authorized_keys"
chmod 600 "$HOME/.ssh/authorized_keys"

echo "[3/4] Scripts dans le PATH"
chmod +x "$REPO"/scripts/*.sh "$REPO"/scripts/*.py
sudo ln -sf "$REPO/scripts/capture.sh" /usr/local/bin/capture.sh
sudo ln -sf "$REPO/scripts/hackmd-push.py" /usr/local/bin/hackmd-push.py
grep -q 'TP_REPO=' "$HOME/.zshrc" 2>/dev/null || echo "export TP_REPO=$REPO" >> "$HOME/.zshrc"

echo "[4/4] Token HackMD (rien ne s'affiche pendant la saisie, Entrée vide = passer)"
mkdir -p "$HOME/.config/hackmd" && chmod 700 "$HOME/.config/hackmd"
read -rs -p "Token HackMD : " T; echo
if [[ -n "$T" ]]; then
  ( umask 077; printf 'export HACKMD_TOKEN=%q\n' "$T" > "$HOME/.config/hackmd/env" )
  grep -q 'hackmd/env' "$HOME/.zshrc" || echo '[ -f ~/.config/hackmd/env ] && source ~/.config/hackmd/env' >> "$HOME/.zshrc"
  echo "Token enregistré dans ~/.config/hackmd/env (chmod 600)"
fi
unset T
echo "Terminé. Ouvre un nouveau terminal pour charger les variables."
