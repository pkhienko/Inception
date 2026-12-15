FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y php-fpm php-mysql php8.2-zip php8.2-gd mariadb-client curl && \
    rm -rf /var/lib/apt/lists/*

ARG WP_VERSION=7.2
RUN mkdir -p /usr/local/share/wordpress/core && \
    curl -fsSL --retry 3 --retry-all-errors --speed-limit 1024 --speed-time 30 \
        "https://wordpress.org/wordpress-${WP_VERSION}.tar.gz" -o /tmp/wp.tar.gz && \
    tar -xzf /tmp/wp.tar.gz -C /usr/local/share/wordpress/core --strip-components=1 --no-same-owner && \
    rm /tmp/wp.tar.gz /usr/local/share/wordpress/core/wp-config-sample.php

RUN curl -fsSL --retry 3 -o /usr/local/bin/wp \
        https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && \
    chmod +x /usr/local/bin/wp && \
    wp --allow-root --info

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY conf/wp-config.php /usr/local/share/wordpress/wp-config.php
COPY --chmod=755 tools/*.sh /usr/local/bin/

WORKDIR /var/www/html

HEALTHCHECK --interval=3s --timeout=2s --retries=30 --start-period=5m \
    CMD ["php", "-r", "exit(@fsockopen('127.0.0.1', 9000) ? 0 : 1);"]

ENTRYPOINT ["/usr/local/bin/setup_wordpress.sh"]
