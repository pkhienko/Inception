#!/bin/bash
set -euo pipefail

uploads=/srv/wordpress/wp-content/uploads
ftp_home="$uploads/ftp"

password=$(cat /run/secrets/ftp_pwd)
if [ -z "$password" ] || [ -z "$FTP_BIND_IP" ]; then
    echo "Missing FTP password or bind address" >&2
    exit 1
fi

if [[ ! $FTP_USER =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
    echo "Invalid FTP_USER" >&2
    exit 1
fi

if ! id "$FTP_USER" >/dev/null 2>&1; then
    useradd --system --gid www-data --no-create-home \
        --home-dir "$ftp_home" --shell /usr/sbin/nologin "$FTP_USER"
else
    home_and_shell=$(getent passwd "$FTP_USER" | cut -d: -f6,7)
    if [ "$home_and_shell" != "$ftp_home:/usr/sbin/nologin" ]; then
        echo "FTP_USER conflicts with an existing account" >&2
        exit 1
    fi
fi

printf '%s\n' "$FTP_USER" > /etc/vsftpd.users
printf '%s:%s\n' "$FTP_USER" "$password" | chpasswd
unset password

if [ ! -d "$uploads" ]; then
    install -d -o www-data -g www-data -m 0755 "$uploads"
fi

install -d -o root -g root -m 0755 "$ftp_home"
install -d -o www-data -g www-data -m 2775 "$ftp_home/files"

exec /usr/sbin/vsftpd /etc/vsftpd.conf -opasv_address="$FTP_BIND_IP"
