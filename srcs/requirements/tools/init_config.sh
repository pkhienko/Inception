#!/bin/bash
set -eu
umask 077
install -d -m 700 secrets

for name in db_pwd db_root_pwd wp_user_pwd wp_admin_pwd ftp_pwd goaccess_pwd; do
    file="secrets/$name.txt"

    if [ ! -e "$file" ] && [ ! -L "$file" ]; then
        password=$(openssl rand -hex 32)
        temp=$(mktemp secrets/.secret.XXXXXX)
        trap 'rm -f "$temp"' EXIT
        printf '%s' "$password" > "$temp"

        if ln -T "$temp" "$file" 2>/dev/null; then
            printf '%s.txt: %s\n' "$name" "$password"
        fi
        rm -f "$temp"
    fi

    if [ ! -f "$file" ] || [ ! -s "$file" ] || [ -L "$file" ]; then
        echo "Missing, empty or invalid secret: $file" >&2
        exit 1
    fi
done
