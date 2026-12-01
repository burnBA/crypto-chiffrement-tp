#!/usr/bin/env bash
# hwsim-up.sh : banc Wi-Fi 802.11 100 % logiciel pour le Bloc 4 (TP18 a TP20).
#
# Aucune carte Wi-Fi physique. Le module noyau mac80211_hwsim cree des radios
# virtuelles qui partagent un "medium radio" simule : les trames 802.11 emises
# par l'AP et le client traversent reellement ce medium et sont capturables en
# mode moniteur. C'est un banc d'essai simule, pas une interface materielle.
#
# Architecture :
#   phy0 / wlan0  -> AP      (hostapd)        root netns   02:00:00:00:00:00
#   phy1 / wlan1  -> client  (wpa_supplicant) netns "sta"  02:00:00:00:01:00
#   phy2 / wlan2  -> moniteur (capture EAPOL/802.11)        root netns
#
# Le client est isole dans un network namespace : sans cela, deux interfaces du
# meme hote sur le meme sous-reseau IP dialoguent via loopback et AUCUNE trame ne
# passe par l'air. Le netns force le trafic data (ping du TP19) a transiter par la
# radio hwsim, donc a etre chiffre WPA2 puis dechiffrable par airdecap-ng.
#
# Usage : sudo ./hwsim-up.sh            (charge 3 radios, fixe MAC, prepare netns)
set -euo pipefail

AP_MAC="02:00:00:00:00:00"
STA_MAC="02:00:00:00:01:00"
CHANNEL="${CHANNEL:-6}"

echo "== Nettoyage eventuel =="
ip netns pstree 2>/dev/null >/dev/null || true
ip netns del sta 2>/dev/null || true
modprobe -r mac80211_hwsim 2>/dev/null || true
rfkill unblock all 2>/dev/null || true
sleep 1

echo "== Chargement de 3 radios virtuelles hwsim =="
modprobe mac80211_hwsim radios=3
sleep 1

# Association phy <-> interface (l'ordre de nommage peut varier : on resout par nom)
phy_of() { basename "$(readlink -f "/sys/class/net/$1/phy80211")"; }
AP_IF=wlan0 ; STA_IF=wlan1 ; MON_IF=wlan2
PHY_AP=$(phy_of "$AP_IF") ; PHY_STA=$(phy_of "$STA_IF") ; PHY_MON=$(phy_of "$MON_IF")
echo "  AP=$AP_IF/$PHY_AP  STA=$STA_IF/$PHY_STA  MON=$MON_IF/$PHY_MON"

echo "== NetworkManager ne doit pas gerer ces interfaces =="
nmcli device set "$AP_IF"  managed no 2>/dev/null || true
nmcli device set "$MON_IF" managed no 2>/dev/null || true

echo "== MAC fixes (lisibilite des captures) =="
ip link set "$AP_IF" down ; ip link set "$AP_IF" address "$AP_MAC"
ip link set "$STA_IF" down; ip link set "$STA_IF" address "$STA_MAC"

echo "== Interface moniteur sur le canal $CHANNEL =="
ip link set "$MON_IF" down
iw dev "$MON_IF" set type monitor
ip link set "$MON_IF" up
iw dev "$MON_IF" set channel "$CHANNEL"

echo "== Client isole dans le netns 'sta' =="
ip netns add sta
iw phy "$PHY_STA" set netns name sta
ip netns exec sta ip link set lo up

echo
echo "Banc pret. Canal $CHANNEL."
echo "  AP      : $AP_IF ($AP_MAC) dans le netns racine"
echo "  Client  : $STA_IF ($STA_MAC) dans le netns 'sta'"
echo "  Moniteur: $MON_IF (capture)"
