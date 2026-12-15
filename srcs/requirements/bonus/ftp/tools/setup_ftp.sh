#!/bin/bash
set -euo pipefail

uploads=/srv/wordpress/wp-content/uploads
ftp_home="$uploads/ftp"

configure_account() {
    local password
    password=$(cat /run/secrets/ftp_pwd)
    : "${password:?FTP password is empty}"

    if [[ ! ${FTP_USER:-} =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
        echo "Invalid FTP_USER" >&2
        exit 1
    fi

    if ! id "$FTP_USER" >/dev/null 2>&1; then
        useradd --system --gid www-data --no-create-home \
            --home-dir "$ftp_home" --shell /usr/sbin/nologin "$FTP_USER"
    elif [[ $(getent passwd "$FTP_USER" | cut -d: -f6,7) != "$ftp_home:/usr/sbin/nologin" ]]; then
        echo "FTP_USER conflicts with an existing account" >&2
        exit 1
    fi
    printf '%s\n' "$FTP_USER" > /etc/vsftpd.users
    printf '%s:%s\n' "$FTP_USER" "$password" | chpasswd
}

prepare_uploads() {
    if [ ! -d "$uploads" ]; then
        install -d -o www-data -g www-data -m 0755 "$uploads"
    fi

    # Only the files subdirectory should be writable by the FTP user.
    install -d -o root -g root -m 0755 "$ftp_home"
    install -d -o www-data -g www-data -m 2775 "$ftp_home/files"
}

: "${FTP_BIND_IP:?FTP bind address is missing}"
configure_account
prepare_uploads
exec /usr/sbin/vsftpd /etc/vsftpd.conf -opasv_address="$FTP_BIND_IP"
