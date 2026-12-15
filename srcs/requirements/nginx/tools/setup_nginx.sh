#!/bin/bash
set -eu

/usr/local/bin/generate_ssl.sh

if [ -f /run/secrets/goaccess_pwd ]; then
    auth_file=/etc/nginx/goaccess.htpasswd
    hash=$(openssl passwd -apr1 -stdin < /run/secrets/goaccess_pwd)
    printf 'viewer:%s\n' "$hash" > "$auth_file"
    chown root:www-data "$auth_file"
    chmod 0640 "$auth_file"
fi

echo "Start NGINX"

exec nginx -g "daemon off;"
