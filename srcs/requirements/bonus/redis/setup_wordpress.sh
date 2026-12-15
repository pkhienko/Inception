#!/bin/bash
set -euo pipefail

wp_cli() {
    wp --allow-root --path=/var/www/html "$@"
}

if ! wp_cli plugin is-installed redis-cache; then
    wp_cli plugin install redis-cache --version=3.0.2
fi

if ! wp_cli plugin is-active redis-cache; then
    wp_cli plugin activate redis-cache
fi

# The drop-in makes WordPress use Redis for its object cache.
if [ ! -f /var/www/html/wp-content/object-cache.php ]; then
    wp_cli redis enable
fi
