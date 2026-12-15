#!/bin/bash
set -euo pipefail

site=/var/www/html
template=/usr/local/share/wordpress

wp_cli() {
    wp --allow-root --path="$site" "$@"
}

check_usernames() {
    if [[ ${WP_ADMIN_USER,,} == *admin* || ${WP_ADMIN_USER,,} == "${WP_USER,,}" ]]; then
        echo 'Choose distinct WordPress users and omit "admin" from the administrator name.' >&2
        exit 1
    fi
}

prepare_site() {
    install -d -m 0755 /run/php
    # PHP-FPM needs read access to these two secrets as www-data.
    install -d -o root -g www-data -m 0750 /run/inception
    install -o root -g www-data -m 0640 /run/secrets/db_pwd /run/secrets/wp_auth_seed /run/inception/

    if [ ! -f wp-settings.php ]; then
        echo "Copy WordPress core from the image"
        cp -a "$template/core/." "$site/"
    fi
    install -o root -g www-data -m 0640 "$template/wp-config.php" "$site/wp-config.php"
}

wait_for_database() {
    local attempt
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

install_site() {
    if wp_cli core is-installed; then
        echo "WordPress already installed"
    else
        echo "Install WordPress"
        wp_cli core install --url="https://${DOMAIN_NAME}" --title="$WP_TITLE" \
            --admin_user="$WP_ADMIN_USER" --admin_email="$WP_ADMIN_EMAIL" \
            --admin_password="$WP_ADMIN_PWD" --skip-email
    fi

    if wp_cli user get "$WP_USER" >/dev/null 2>&1; then
        echo "WordPress user already exists"
    else
        echo "Create WordPress user"
        wp_cli user create "$WP_USER" "$WP_USER_EMAIL" --role=author --user_pass="$WP_USER_PWD"
    fi
}

DB_PWD=$(cat /run/secrets/db_pwd)
WP_USER_PWD=$(cat /run/secrets/wp_user_pwd)
WP_ADMIN_PWD=$(cat /run/secrets/wp_admin_pwd)

cd "$site"
check_usernames
prepare_site
wait_for_database
install_site

if [ -f /run/inception-redis-setup.sh ]; then
    bash /run/inception-redis-setup.sh
fi

# Keep the FTP jail owned by root when WordPress restarts.
find wp-content -path wp-content/uploads/ftp -prune -o -exec chown -h www-data:www-data {} +
exec php-fpm8.2 -F
