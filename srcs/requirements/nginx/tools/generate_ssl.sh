#!/bin/bash
set -eu

SSL_KEY="/etc/nginx/ssl/nginx-selfsigned.key"
SSL_CRT="/etc/nginx/ssl/nginx-selfsigned.crt"

if [ -s "$SSL_KEY" ] && [ -s "$SSL_CRT" ]; then
    exit 0
fi

openssl req -x509 -nodes -days 365 \
    -newkey rsa:2048 \
    -keyout "$SSL_KEY" \
    -out "$SSL_CRT" \
    -subj "/CN=${DOMAIN_NAME}" \
    -addext "subjectAltName=DNS:${DOMAIN_NAME},DNS:*.${DOMAIN_NAME}"
