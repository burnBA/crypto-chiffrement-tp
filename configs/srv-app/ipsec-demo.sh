#!/usr/bin/env bash
# ipsec-demo : actions de la démo IPsec côté srv-app (installé en /usr/local/sbin/ipsec-demo par demo-ipsec.ps1).
#   ipsec-demo etat              SA IKE et ESP en cours (algorithmes, SPI, compteurs)
#   ipsec-demo profil avant|durci  bascule la config swanctl puis relance le tunnel
#   ipsec-demo ping              5 pings site B -> site A à travers le tunnel (motif « IPSEC-DEMO-LIVE! »)
#   ipsec-demo rekey             renouvellement forcé de la SA ESP (nouvel échange DH si PFS)
#   ipsec-demo ikev1             tentative IKEv1 Main Mode vers rtr-lab avec la bonne PSK
#   ipsec-demo ancienne          tentative IKEv2 avec l'ancienne suite AES-CBC / SHA-256 / MODP 2048
#   ipsec-demo cles              clés de session ESP dans le noyau (ip xfrm state, lab uniquement)
set -uo pipefail
CONF=/etc/swanctl/conf.d/tp16-lab.conf
CHILD=site-b-vers-site-a
sw() { swanctl "$@" 2>/dev/null; }

tentative() {  # $1 = nom, $2 = version IKE, $3 = proposition
  cat > /etc/swanctl/conf.d/zz-demo-test.conf <<S
connections {
  $1 {
    version = $2
    local_addrs = 10.10.10.10
    remote_addrs = 10.10.10.1
    proposals = $3
    local  { auth = psk
             id = 10.10.10.10 }
    remote { auth = psk
             id = 10.10.10.1 }
    children { $1 { local_ts = 10.50.2.0/24
                    remote_ts = 10.50.1.0/24 } }
  }
}
S
  sw --load-conns >/dev/null
  echo "-> swanctl --initiate --ike $1   (IKEv$2, $3)"
  timeout 25 swanctl --initiate --ike "$1" --timeout 15 2>&1 \
    | grep -v '^plugin' | grep -E 'initiating|NO_PROPOSAL|failed|successfully' | sed 's/^/   /'
  sw --terminate --ike "$1" >/dev/null
  rm -f /etc/swanctl/conf.d/zz-demo-test.conf
  sw --load-conns >/dev/null
}

case "${1:-etat}" in
  etat)
    sw --list-sas | grep -vE '^\s+(local|remote) +[0-9]' ;;
  profil)
    case "${2:?avant|durci}" in
      avant) IKE=aes256-sha256-modp2048;       ESP=aes256-sha256-modp2048 ;;
      durci) IKE=aes256gcm16-prfsha384-ecp384; ESP=aes256gcm16-ecp384 ;;
      *) echo "profil inconnu : $2" >&2; exit 1 ;;
    esac
    sed -i -E "s/^( *)version = .*/\1version = 2/; s/^( *)proposals = .*/\1proposals = $IKE/; s/^( *)esp_proposals = .*/\1esp_proposals = $ESP/" "$CONF"
    grep -E 'version|proposals' "$CONF" | sed 's/^ */   /'
    sw --load-conns >/dev/null
    sw --terminate --ike rtr-lab >/dev/null; sleep 2 ;;
  ping)
    ping -c 5 -i 0.5 -W 2 -I 10.50.2.1 -p 49505345432d44454d4f2d4c49564521 10.50.1.1 | tail -2 ;;
  rekey)
    echo "-> SPI avant : $(ip xfrm state | grep -o 'spi 0x[0-9a-f]*' | tr '\n' ' ')"
    sw --rekey --child "$CHILD" >/dev/null; sleep 3
    echo "-> SPI après : $(ip xfrm state | grep -o 'spi 0x[0-9a-f]*' | tr '\n' ' ')"
    sw --list-sas | grep -E "$CHILD|in  |out " ;;
  ikev1)    tentative demo-ikev1 1 aes256-sha256-modp2048 ;;
  ancienne) tentative demo-ancienne-suite 2 aes256-sha256-modp2048 ;;
  cles)     ip xfrm state | grep -E 'src|spi|enc|auth|aead' ;;
  *) sed -n '2,10p' "$0"; exit 1 ;;
esac
