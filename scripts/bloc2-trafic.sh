#!/usr/bin/env bash
# bloc2-trafic.sh : génère le trafic des TP8 à TP11 depuis Kali vers srv-app et le capture.
#   bloc2-trafic.sh tp08|tp09|tp10|tp11
# Compte de test du lab (énoncé) : etudiant / Test123!  -- jamais réutilisé hors du lab.
set -uo pipefail
source "$(dirname "$0")/tp-lib.sh"
SRV=10.10.10.10 U=etudiant P='Test123!'
SSHOPT=(-o StrictHostKeyChecking=accept-new -o PubkeyAuthentication=no -o PreferredAuthentications=password)

tp08() {
  cap_start TP08 HTTP_Login_Clair
  curl -s -X POST -d "login=$U&password=$P" http://$SRV:8000/login
  sleep 1
  curl -s -u "$U:$P" http://$SRV:8000/basic
  sleep 1
  curl -s -X POST -d "login=$U&password=mauvais" http://$SRV:8000/login
  cap_stop
}

tp09() {
  cap_start TP09 FTP_Clair
  ftp -inv $SRV <<F
user $U $P
pwd
ls
get rapport.txt /tmp/rapport-ftp.txt
put /etc/hostname depot-kali.txt
bye
F
  cap_stop
  cap_start TP09 SFTP_Chiffre
  expect <<X
set timeout 20
spawn sftp ${SSHOPT[*]} $U@$SRV
expect "password:" { send "$P\r" }
expect "sftp>" { send "ls\r" }
expect "sftp>" { send "get rapport.txt /tmp/rapport-sftp.txt\r" }
expect "sftp>" { send "bye\r" }
expect eof
X
  cap_stop
}

tp10() {  # send -s : une frappe toutes les 150 ms, comme une saisie humaine
  cap_start TP10 Telnet_Clair
  expect <<X
set timeout 20
set send_slow {1 .15}
spawn telnet $SRV 23
expect "login:" { send -s "$U\r" }
expect "assword:" { send -s "$P\r" }
expect "\\$ " { send -s "whoami\r" }
expect "\\$ " { send -s "cat /etc/hostname\r" }
expect "\\$ " { send -s "exit\r" }
expect eof
X
  cap_stop
  cap_start TP10 SSH_Chiffre
  expect <<X
set timeout 20
set send_slow {1 .15}
spawn ssh ${SSHOPT[*]} $U@$SRV
expect "password:" { send -s "$P\r" }
expect "\\$ " { send -s "whoami\r" }
expect "\\$ " { send -s "cat /etc/hostname\r" }
expect "\\$ " { send -s "exit\r" }
expect eof
X
  cap_stop
}

tp11() {
  cap_start TP11 Mail_SMTP_POP3_IMAP
  expect <<X
set timeout 20
spawn telnet $SRV 25
expect "220 " { send "EHLO kali.lab\r" }
expect "250 " { send "MAIL FROM:<etudiant@lab.local>\r" }
expect "250 " { send "RCPT TO:<prof@lab.local>\r" }
expect "250 " { send "DATA\r" }
expect "354 " { send "Subject: Notes du TP11\r\rBonjour, voici mes notes confidentielles.\r.\r" }
expect "250 " { send "QUIT\r" }
expect eof
X
  sleep 2
  expect <<X
set timeout 20
spawn telnet $SRV 110
expect "+OK" { send "USER $U\r" }
expect "+OK" { send "PASS $P\r" }
expect "+OK" { send "LIST\r" }
expect "." { send "RETR 1\r" }
expect "\r\n.\r\n" { send "QUIT\r" }
expect eof
X
  sleep 1
  expect <<X
set timeout 20
spawn telnet $SRV 143
expect "OK" { send "a1 LOGIN $U $P\r" }
expect "a1 OK" { send "a2 SELECT INBOX\r" }
expect "a2 OK" { send "a3 FETCH 1 BODY\[HEADER.FIELDS (SUBJECT FROM)\]\r" }
expect "a3 OK" { send "a4 LOGOUT\r" }
expect eof
X
  cap_stop
}

"${1:?tp08|tp09|tp10|tp11}"
