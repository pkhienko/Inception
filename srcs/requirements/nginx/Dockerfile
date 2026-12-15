FROM debian:bookworm

RUN apt-get update && \
    apt-get install nginx openssl procps -y && \
    rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/nginx/ssl && touch /var/log/nginx/access.log

COPY conf/default /etc/nginx/nginx.conf
COPY --chmod=755 tools/*.sh /usr/local/bin/

ENTRYPOINT ["/usr/local/bin/setup_nginx.sh"]
