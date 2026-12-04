# demo-ipsec.ps1 : démo live du durcissement IPsec (tunnel TP16 rtr-lab <-> srv-app), depuis le PC.
#
#   .\scripts\demo-ipsec.ps1 -Installer    copie les scripts sur srv-app et rtr-lab (une seule fois)
#   .\scripts\demo-ipsec.ps1               démo complète, pas à pas (Entrée entre chaque étape)
#   .\scripts\demo-ipsec.ps1 -SansPause    même chose sans pause (répétition, enregistrement vidéo)
#   .\scripts\demo-ipsec.ps1 -Etat         état du tunnel seulement
#
# Déroulé : profil « avant » (AES-CBC / SHA-256 / MODP 2048) -> IKEv1 refusé -> bascule vers le profil
# « durci » (AES-GCM / PRF SHA-384 / ECP-384, PFS) -> renouvellement de la SA ESP -> IKEv1 et ancienne
# suite refusés. Le lab reste en profil durci à la fin.
# Accès : alias SSH srv-app et rtr-lab (ProxyJump jarvis), comme pour le reste du lab.
param([switch]$Installer, [switch]$SansPause, [switch]$Etat)

$Depot = Split-Path -Parent $PSScriptRoot
$etape = 0

function Titre($texte) {
    $script:etape++
    Write-Host ""
    Write-Host ("=" * 78) -ForegroundColor DarkCyan
    Write-Host (" Étape {0} : {1}" -f $script:etape, $texte) -ForegroundColor Cyan
    Write-Host ("=" * 78) -ForegroundColor DarkCyan
}
function Explique($texte) { Write-Host "  $texte" -ForegroundColor Gray }
function Pause-Demo {
    if (-not $SansPause) { Read-Host "`n  [Entrée pour continuer]" | Out-Null } else { Start-Sleep -Seconds 2 }
}
function Srv($cmd) {
    Write-Host "  srv-app$ sudo ipsec-demo $cmd" -ForegroundColor Yellow
    ssh srv-app "sudo /usr/local/sbin/ipsec-demo $cmd" 2>$null | ForEach-Object { "    $_" }
}
function Rtr-Profil($profil) {
    Write-Host "  rtr-lab$ vbash /config/scripts/ipsec-$profil.sh   (commit VyOS, ~15 s)" -ForegroundColor Yellow
    ssh rtr-lab "vbash /config/scripts/ipsec-$profil.sh" 2>$null | Out-Null
}
function Rtr-Etat {
    Write-Host "  rtr-lab$ sudo swanctl --list-sas" -ForegroundColor Yellow
    ssh rtr-lab "sudo swanctl --list-sas 2>/dev/null | grep -E 'IKEv|AES|ESP:'" 2>$null | ForEach-Object { "    $_" }
}

if ($Installer) {
    scp "$Depot\configs\srv-app\ipsec-demo.sh" srv-app:/tmp/ipsec-demo-helper.sh
    ssh srv-app "sudo install -m 755 /tmp/ipsec-demo-helper.sh /usr/local/sbin/ipsec-demo && sudo sed -i 's/\r$//' /usr/local/sbin/ipsec-demo"
    scp "$Depot\configs\vyos\ipsec-avant.sh" "$Depot\configs\vyos\ipsec-durci.sh" rtr-lab:/config/scripts/
    ssh rtr-lab "sed -i 's/\r$//' /config/scripts/ipsec-avant.sh /config/scripts/ipsec-durci.sh"
    Write-Host "Scripts installés sur srv-app (/usr/local/sbin/ipsec-demo) et rtr-lab (/config/scripts/)." -ForegroundColor Green
    return
}
if ($Etat) { Srv "etat"; Rtr-Etat; return }

Titre "Point de départ : la config du TP16 (« avant »)"
Explique "IKEv2 + AES-256-CBC + HMAC-SHA-256 + Diffie-Hellman groupe 14 (MODP 2048 bits)."
Rtr-Profil "avant"
Srv "profil avant"
Srv "ping"
Srv "etat"
Pause-Demo

Titre "Tentative IKEv1 (Main Mode) avec la bonne clé pré-partagée"
Explique "IKEv1 : protocole de 1998, Aggressive Mode exposant le hash de la PSK, plus maintenu (RFC 9395)."
Explique "La connexion est déclarée en version = 2 des deux côtés : rtr-lab doit refuser."
Srv "ikev1"
Pause-Demo

Titre "Durcissement : AES-GCM + PRF SHA-384 + ECP-384 (DH 20), PFS à chaque renouvellement"
Explique "Même commande des deux côtés : la proposition doit correspondre, sinon NO_PROPOSAL_CHOSEN."
Rtr-Profil "durci"
Srv "profil durci"
Srv "ping"
Srv "etat"
Rtr-Etat
Pause-Demo

Titre "PFS : renouvellement forcé de la SA ESP (CREATE_CHILD_SA)"
Explique "Nouveau Diffie-Hellman ECP-384 : nouvelles clés, nouveaux SPI, sans lien avec les précédentes."
Srv "rekey"
Pause-Demo

Titre "Preuves du durcissement : IKEv1 et ancienne suite refusés"
Srv "ikev1"
Srv "ancienne"
Explique "Les deux tentatives reçoivent NO_PROPOSAL_CHOSEN : seul IKEv2 avec GCM / SHA-384 / ECP-384 passe."
Srv "ping"
Write-Host "`nFin de la démo : le tunnel reste en profil durci." -ForegroundColor Green
