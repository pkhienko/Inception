#!/bin/bash
set -eu

DB_PWD=$(cat /run/secrets/db_pwd)
DB_ROOT_PWD=$(cat /run/secrets/db_root_pwd)

data_dir=/var/lib/mysql
marker="$data_dir/.inception-initialized"

initialize_database() {
    if [[ ! $DB_NAME =~ ^[A-Za-z0-9]+$ || ! $DB_USER =~ ^[A-Za-z0-9_]+$ ]]; then
        echo "Use letters and digits for DB_NAME. DB_USER also allows underscores." >&2
        exit 1
    fi

    if [[ ! $DB_PWD =~ ^[A-Za-z0-9]+$ || ! $DB_ROOT_PWD =~ ^[A-Za-z0-9]+$ ]]; then
        echo "Use letters and digits for database passwords." >&2
        exit 1
    fi

    if [ ! -d "$data_dir/mysql" ]; then
        echo "Initialize MariaDB"
        mariadb-install-db --user=mysql --datadir="$data_dir" --skip-test-db
    fi

    mariadbd --bootstrap --user=mysql --datadir="$data_dir" <<SQL
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;
CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_PWD';
ALTER USER '$DB_USER'@'%' IDENTIFIED BY '$DB_PWD';
GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'%';
SET PASSWORD FOR 'root'@'localhost' = PASSWORD('$DB_ROOT_PWD');
SQL
}

install -d -o mysql -g mysql /run/mysqld
chown -R mysql:mysql "$data_dir"

if [ ! -f "$marker" ]; then
    initialize_database
    touch "$marker"
fi

exec mariadbd
