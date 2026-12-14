#!/bin/bash
set -euo pipefail

DB_PWD=$(cat /run/secrets/db_pwd)
WP_USER_PWD=$(cat /run/secrets/wp_user_pwd)
WP_ADMIN_PWD=$(cat /run/secrets/wp_admin_pwd)

if [[ ${WP_ADMIN_USER,,} == *admin* || ${WP_ADMIN_USER,,} == "${WP_USER,,}" ]]; then
    echo 'Choose distinct WordPress users and omit "admin" from the administrator name.' >&2
    exit 1
fi

install -d -m 0755 /run/php
install -d -o root -g www-data -m 0750 /run/inception
install -o root -g www-data -m 0640 /run/secrets/db_pwd /run/inception/db_pwd
install -o root -g www-data -m 0640 /run/secrets/wp_auth_seed /run/inception/wp_auth_seed

cd /var/www/html

if [ ! -f wp-settings.php ]; then
    echo "Copy WordPress core from the image"
    cp -a /usr/local/share/wordpress/core/. /var/www/html/
fi

install -o root -g www-data -m 0640 \
    /usr/local/share/wordpress/wp-config.php /var/www/html/wp-config.php

echo "Wait MariaDB"
db_check=(mariadb --protocol=tcp --connect-timeout=2 -h"${DB_HOST}"
    -u"${DB_USER}" -p"${DB_PWD}" --database="${DB_NAME}" -Nse "SELECT 1")
db_ready=false
for _ in {1..30}; do
    if timeout 3 "${db_check[@]}" >/dev/null 2>&1; then
        db_ready=true
        break
    fi
    sleep 1
done
if [ "$db_ready" = false ]; then
    echo "MariaDB is not ready. Check the database configuration and secrets." >&2
    exit 1
fi

if ! wp core is-installed --allow-root --path=/var/www/html; then
    echo "Install WordPress"

    wp core install --allow-root \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --admin_password="${WP_ADMIN_PWD}" \
        --skip-email \
        --path=/var/www/html
else
    echo "WordPress already installed"
fi

if ! wp user get "${WP_USER}" --allow-root --path=/var/www/html >/dev/null 2>&1; then
    echo "Create WordPress user"

    wp user create --allow-root \
        "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PWD}" \
        --path=/var/www/html
else
    echo "WordPress user already exists"
fi

if [ -f /run/inception-redis-setup.sh ]; then
    bash /run/inception-redis-setup.sh
fi

# FTP manages its own chroot and upload permissions across restarts.
find wp-content -path wp-content/uploads/ftp -prune -o -exec chown -h www-data:www-data {} +
exec php-fpm8.2 -F
