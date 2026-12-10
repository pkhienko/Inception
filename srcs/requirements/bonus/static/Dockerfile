FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx && \
    rm -rf /var/lib/apt/lists/*

COPY conf/default /etc/nginx/sites-available/default
COPY site/index.html /var/www/static/index.html

CMD ["nginx", "-g", "daemon off;"]
