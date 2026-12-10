#!/bin/bash
set -euo pipefail

SECRETS_DIR="secrets"
umask 077
install -d -m 0700 "$SECRETS_DIR"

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

	if ln -T -- "$temp" "$path" 2>/dev/null; then
		if [[ "$print_value" == yes ]]; then
			printf '%s: %s\n' "$name" "$password"
		fi
	elif [[ ! -f "$path" || ! -s "$path" ]]; then
		printf 'Unable to create secret file: %s\n' "$path" >&2
		return 1
	fi
)

init_secret "db_pwd.txt"
init_secret "db_root_pwd.txt"
init_secret "wp_user_pwd.txt"
init_secret "wp_admin_pwd.txt"
init_secret "wp_auth_seed.txt" no

if [[ ${1:-} == --bonus ]]; then
	init_secret "ftp_pwd.txt"
fi

if [[ ${1:-} == --bonus || ${1:-} == --backup ]]; then
	init_secret "restic_pwd.txt" no
fi
