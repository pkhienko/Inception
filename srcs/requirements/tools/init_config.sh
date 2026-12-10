#!/bin/bash
set -euo pipefail

SECRETS_DIR="secrets"
umask 077
install -d -m 0700 "$SECRETS_DIR"

init_secret() (
	local name="$1" mode="$2"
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
	chmod "$mode" "$temp"

	if ln -T -- "$temp" "$path" 2>/dev/null; then
		printf '%s: %s\n' "$name" "$password"
	elif [[ ! -f "$path" || ! -s "$path" ]]; then
		printf 'Unable to create secret file: %s\n' "$path" >&2
		return 1
	fi
)

# WordPress reads the mounted database password as www-data.
init_secret "db_pwd.txt" 0644
init_secret "db_root_pwd.txt" 0600
init_secret "wp_user_pwd.txt" 0600
init_secret "wp_admin_pwd.txt" 0600
