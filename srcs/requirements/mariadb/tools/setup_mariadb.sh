#!/bin/bash
set -euo pipefail

: "${DB_NAME:?}" "${DB_USER:?}"
DB_PWD=$(< /run/secrets/db_pwd)
DB_ROOT_PWD=$(< /run/secrets/db_root_pwd)
: "${DB_PWD:?}" "${DB_ROOT_PWD:?}"

data_dir=/var/lib/mysql
marker="$data_dir/.inception-initialized"

initialize_database() {
    if [ ! -d "$data_dir/mysql" ]; then
        echo "Initialize MariaDB"
        mariadb-install-db --user=mysql --datadir="$data_dir" --skip-test-db
    fi

    # Escape SQL identifiers and the wildcard characters used by GRANT.
    local db_name grant_name db_user db_password root_password
    db_name=${DB_NAME//\`/\`\`}
    grant_name=${db_name//_/\\_}
    grant_name=${grant_name//%/\\%}
    # SQL strings use doubled quotes with NO_BACKSLASH_ESCAPES.
    db_user=${DB_USER//\'/\'\'}
    db_password=${DB_PWD//\'/\'\'}
    root_password=${DB_ROOT_PWD//\'/\'\'}

    # Load the grant tables before executing account statements in bootstrap mode.
    mariadbd --bootstrap --user=mysql --datadir="$data_dir" <<SQL
FLUSH PRIVILEGES;
SET SESSION sql_mode = 'NO_BACKSLASH_ESCAPES';
CREATE DATABASE IF NOT EXISTS \`$db_name\`;
CREATE USER IF NOT EXISTS '$db_user'@'%' IDENTIFIED BY '$db_password';
ALTER USER '$db_user'@'%' IDENTIFIED BY '$db_password';
GRANT ALL PRIVILEGES ON \`$grant_name\`.* TO '$db_user'@'%';
SET PASSWORD FOR 'root'@'localhost' = PASSWORD('$root_password');
SQL
}

install -d -o mysql -g mysql /run/mysqld
chown -R mysql:mysql "$data_dir"

# Record success only after the setup SQL has finished.
if [ ! -f "$marker" ]; then
    initialize_database
    touch "$marker"
fi

exec mariadbd
