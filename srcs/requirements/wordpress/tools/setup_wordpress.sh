#!/bin/bash
set -eu

cd /var/www/html
DB_PWD=$(cat /run/secrets/db_pwd)
WP_USER_PWD=$(cat /run/secrets/wp_user_pwd)
WP_ADMIN_PWD=$(cat /run/secrets/wp_admin_pwd)

check_usernames() {
    if [[ ${WP_ADMIN_USER,,} == *admin* || ${WP_ADMIN_USER,,} == "${WP_USER,,}" ]]; then
        echo 'Choose distinct WordPress users and omit "admin" from the administrator name.' >&2
        exit 1
    fi
}

wait_for_database() {
    echo "Waiting for MariaDB"
    for attempt in {1..30}; do
        if timeout 3 mariadb --protocol=tcp --connect-timeout=2 \
            --host="$DB_HOST" --user="$DB_USER" --password="$DB_PWD" \
            --database="$DB_NAME" --execute="SELECT 1" >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    echo "MariaDB is not ready. Check the database configuration and secrets." >&2
    return 1
}

create_config() (
    old_config=3aa261f0fd908f241ee8b3a8c31ff8b4ae9799f788867615579ac984aa1aebba
    if [ -f wp-config.php ] && ! echo "$old_config  wp-config.php" | sha256sum --check --status; then
        return
    fi

    umask 077
    wp --allow-root config create --config-file=/run/wp-config.php --force \
        --dbname="$DB_NAME" --dbuser="$DB_USER" --dbpass="$DB_PWD" \
        --dbhost="$DB_HOST" --dbcharset=utf8mb4 --extra-php <<'PHP'
define('WP_REDIS_HOST', getenv('WP_REDIS_HOST') ?: '127.0.0.1');
define('WP_REDIS_DISABLED', !getenv('WP_REDIS_HOST'));
PHP
    install -g www-data -m 0640 /run/wp-config.php wp-config.php
    rm /run/wp-config.php
)

install_site() {
    if ! wp --allow-root core is-installed; then
        echo "Install WordPress"
        wp --allow-root core install --url="https://${DOMAIN_NAME}" --title="$WP_TITLE" \
            --admin_user="$WP_ADMIN_USER" --admin_email="$WP_ADMIN_EMAIL" \
            --admin_password="$WP_ADMIN_PWD" --skip-email
    fi

    if ! wp --allow-root user get "$WP_USER" >/dev/null 2>&1; then
        echo "Create WordPress user"
        wp --allow-root user create "$WP_USER" "$WP_USER_EMAIL" --role=author --user_pass="$WP_USER_PWD"
    fi
}

check_usernames
mkdir -p /run/php
if [ ! -f wp-settings.php ]; then
    cp -a /usr/local/share/wordpress/core/. .
fi

wait_for_database
create_config
install_site

if [ -n "${WP_REDIS_HOST:-}" ]; then
    /usr/local/bin/setup_redis.sh
fi

find wp-content -path wp-content/uploads/ftp -prune -o -exec chown -h www-data:www-data {} +
exec php-fpm8.2 -F
