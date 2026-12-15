#!/bin/bash
set -euo pipefail

SECRETS_DIR="secrets"
umask 077
install -d -m 0700 "$SECRETS_DIR"

# Each call uses its own subshell so the EXIT trap cleans up one temporary file.
init_secret() (
    local name="$1" print_value="${2:-yes}"
    local path="$SECRETS_DIR/$name"
    local temp password

    if [[ -f "$path" && -s "$path" ]]; then
        return
    fi

    if [[ -e "$path" || -L "$path" ]]; then
        printf 'Secret file is empty or invalid: %s\n' "$path" >&2
        return 1
    fi

    temp=$(mktemp "$SECRETS_DIR/.$name.XXXXXX")
    trap 'rm -f -- "$temp"' EXIT
    password=$(openssl rand -hex 32)
    printf '%s' "$password" > "$temp"

    # Publish the complete file only if another process has not created it.
    if ln -T -- "$temp" "$path" 2>/dev/null; then
        if [[ "$print_value" == yes ]]; then
            printf '%s: %s\n' "$name" "$password"
        fi
    elif [[ ! -f "$path" || ! -s "$path" ]]; then
        printf 'Unable to create secret file: %s\n' "$path" >&2
        return 1
    fi
)

for account in db db_root wp_user wp_admin ftp goaccess; do
    init_secret "${account}_pwd.txt"
done

# The authentication seed is never printed.
init_secret "wp_auth_seed.txt" no
