#!/bin/bash
set -eu

cd /var/www/html

if ! wp --allow-root plugin is-installed redis-cache; then
    wp --allow-root plugin install redis-cache --version=3.0.2 --activate
elif ! wp --allow-root plugin is-active redis-cache; then
    wp --allow-root plugin activate redis-cache
fi

if [ ! -f wp-content/object-cache.php ]; then
    wp --allow-root redis enable
fi
