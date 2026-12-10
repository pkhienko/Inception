#!/bin/bash

/usr/local/bin/generate_ssl.sh || exit 1

echo "Start NginX"

exec nginx -g "daemon off;"
