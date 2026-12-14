#!/bin/bash
set -eu

/usr/local/bin/generate_ssl.sh

if [ -f /run/secrets/goaccess_pwd ]; then
    hash=$(openssl passwd -apr1 -stdin < /run/secrets/goaccess_pwd)
    printf 'viewer:%s\n' "$hash" > /etc/nginx/goaccess.htpasswd
    chown root:www-data /etc/nginx/goaccess.htpasswd
    chmod 0640 /etc/nginx/goaccess.htpasswd
fi

echo "Start NginX"

exec nginx -g "daemon off;"
