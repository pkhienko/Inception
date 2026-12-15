#!/bin/bash
set -eu

SSL_KEY="/etc/nginx/ssl/nginx-selfsigned.key"
SSL_CRT="/etc/nginx/ssl/nginx-selfsigned.crt"

has_site_certificate() {
    [ -s "$SSL_KEY" ] && [ -s "$SSL_CRT" ] || return 1
    openssl x509 -in "$SSL_CRT" -noout -ext subjectAltName 2>/dev/null |
        grep -Fq "DNS:*.${DOMAIN_NAME}"
}

if has_site_certificate; then
    echo "SSL certificate already exists"
    exit 0
fi

echo "Generate SSL Certificate"
openssl req -x509 -nodes -days 365 \
    -newkey rsa:2048 \
    -keyout "${SSL_KEY}" \
    -out "${SSL_CRT}" \
    -subj "/C=TH/ST=Bangkok/L=Bangkok/O=42Bangkok/OU=Inception/CN=${DOMAIN_NAME}" \
    -addext "subjectAltName=DNS:${DOMAIN_NAME},DNS:*.${DOMAIN_NAME}"
