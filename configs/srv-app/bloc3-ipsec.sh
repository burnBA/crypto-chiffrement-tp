#!/usr/bin/env bash
# TP16 : côté srv-app du VPN IPsec site à site (strongSwan / swanctl), site B = 10.50.2.0/24 (interface dummy).
# PSK de lab uniquement. Lancement depuis le PC :  ssh srv-app 'sudo bash -s' < configs/srv-app/bloc3-ipsec.sh
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -q strongswan-swanctl charon-systemd >/dev/null

# Site B simulé : interface dummy persistante (systemd-networkd)
cat > /etc/systemd/network/50-siteb.netdev <<'N'
[NetDev]
Name=siteb
Kind=dummy
N
cat > /etc/systemd/network/50-siteb.network <<'N'
[Match]
Name=siteb
[Network]
Address=10.50.2.1/24
N
networkctl reload; sleep 2

cat > /etc/swanctl/conf.d/tp16-lab.conf <<'S'
connections {
  rtr-lab {
    version = 2
    local_addrs = 10.10.10.10
    remote_addrs = 10.10.10.1
    proposals = aes256-sha256-modp2048
    local {
      auth = psk
      id = 10.10.10.10
    }
    remote {
      auth = psk
      id = 10.10.10.1
    }
    children {
      site-b-vers-site-a {
        local_ts  = 10.50.2.0/24
        remote_ts = 10.50.1.0/24
        mode = tunnel
        esp_proposals = aes256-sha256-modp2048
        start_action = trap
      }
    }
  }
}
secrets {
  ike-rtr-lab {
    id-1 = 10.10.10.1
    id-2 = 10.10.10.10
    secret = "LabCrypto-IPsec-2026"
  }
}
S
systemctl enable --now strongswan >/dev/null 2>&1 || true
swanctl --load-all
ip -br a show siteb
