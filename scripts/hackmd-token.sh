#!/usr/bin/env bash
# hackmd-token.sh : enregistre le token HackMD sur Kali sans l'afficher.
# Depuis le PC (copier-coller possible) : ssh -t -J jarvis kali@10.10.10.100 "bash ~/crypto-chiffrement-tp/scripts/hackmd-token.sh"
set -euo pipefail
mkdir -p "$HOME/.config/hackmd" && chmod 700 "$HOME/.config/hackmd"
read -rs -p "Token HackMD (invisible, Entrée vide = annuler) : " T; echo
[[ -n "$T" ]] || { echo "Rien enregistré."; exit 0; }
( umask 077; printf 'export HACKMD_TOKEN=%q\n' "$T" > "$HOME/.config/hackmd/env" )
unset T
grep -q 'hackmd/env' "$HOME/.zshrc" 2>/dev/null || echo '[ -f ~/.config/hackmd/env ] && source ~/.config/hackmd/env' >> "$HOME/.zshrc"
echo "Token enregistré dans ~/.config/hackmd/env (chmod 600)."
