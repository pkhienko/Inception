#!/bin/bash
set -euo pipefail

password=$(< /run/secrets/ftp_pwd)
: "${password:?FTP password is empty}" "${FTP_BIND_IP:?FTP bind address is missing}"
printf 'inceptionftp:%s\n' "$password" | chpasswd
unset password

uploads=/srv/wordpress/wp-content/uploads
if [ ! -d "$uploads" ]; then
    install -d -o www-data -g www-data -m 0755 "$uploads"
fi

install -d -o root -g root -m 0755 "$uploads/ftp"
install -d -o www-data -g www-data -m 2775 "$uploads/ftp/files"
exec /usr/sbin/vsftpd /etc/vsftpd.conf -opasv_address="$FTP_BIND_IP"
