FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl php-fpm php-mysql && \
    rm -rf /var/lib/apt/lists/*

RUN mkdir -p /run/php /var/www/adminer && \
    sed -i 's|^listen = .*|listen = 0.0.0.0:9000|' /etc/php/8.2/fpm/pool.d/www.conf && \
    curl -fsSL --retry 3 \
        https://github.com/vrana/adminer/releases/download/v6.3.2/adminer-6.3.2-mysql-en.php \
        -o /var/www/adminer/index.php && \
    echo '38da38c5f5ecd44416c94a254f2120f89e97fec35510992fe69b13ee7e640ba9  /var/www/adminer/index.php' \
        | sha256sum --check

CMD ["php-fpm8.2", "-F"]
