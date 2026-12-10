#!/bin/bash
set -euo pipefail

: "${DB_NAME:?}" "${DB_USER:?}"
DB_PWD=$(< /run/secrets/db_pwd)
DB_ROOT_PWD=$(< /run/secrets/db_root_pwd)
: "${DB_PWD:?}" "${DB_ROOT_PWD:?}"

data_dir=/var/lib/mysql
marker="$data_dir/.inception-initialized"
install -d -o mysql -g mysql /run/mysqld
chown -R mysql:mysql "$data_dir"

if [ ! -f "$marker" ]; then
    if [ ! -d "$data_dir/mysql" ]; then
        echo "Initialize MariaDB"
        mariadb-install-db --user=mysql --datadir="$data_dir"
    fi

    mariadbd --skip-networking &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true' EXIT

    root_args=(--protocol=socket --user=root)
    for _ in {1..30}; do
        if timeout 2 mariadb "${root_args[@]}" -Nse 'SELECT 1' >/dev/null 2>&1; then
            break
        fi
        if timeout 2 mariadb "${root_args[@]}" --password="$DB_ROOT_PWD" \
            -Nse 'SELECT 1' >/dev/null 2>&1; then
            root_args+=(--password="$DB_ROOT_PWD")
            break
        fi
        if ! kill -0 "$pid" 2>/dev/null; then
            echo "MariaDB stopped during bootstrap." >&2
            exit 1
        fi
        sleep 1
    done
    if ! timeout 3 mariadb "${root_args[@]}" -Nse 'SELECT 1' >/dev/null 2>&1; then
        echo "MariaDB bootstrap did not become ready." >&2
        exit 1
    fi

    db_name=${DB_NAME//\`/\`\`}
    grant_name=${db_name//_/\\_}
    grant_name=${grant_name//%/\\%}
    db_user=${DB_USER//\'/\'\'}
    db_password=${DB_PWD//\'/\'\'}
    root_password=${DB_ROOT_PWD//\'/\'\'}
    mariadb "${root_args[@]}" <<SQL
SET SESSION sql_mode = 'NO_BACKSLASH_ESCAPES';
CREATE DATABASE IF NOT EXISTS \`$db_name\`;
CREATE USER IF NOT EXISTS '$db_user'@'%' IDENTIFIED BY '$db_password';
ALTER USER '$db_user'@'%' IDENTIFIED BY '$db_password';
GRANT ALL PRIVILEGES ON \`$grant_name\`.* TO '$db_user'@'%';
SET PASSWORD FOR 'root'@'localhost' = PASSWORD('$root_password');
SQL

    mariadb-admin "${root_args[@]}" shutdown
    wait "$pid"
    trap - EXIT
    touch "$marker"
fi

exec mariadbd
