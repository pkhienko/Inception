FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends mariadb-client restic util-linux && \
    rm -rf /var/lib/apt/lists/*

COPY tools/backup.sh /usr/local/bin/inception-backup

ENTRYPOINT ["sh", "/usr/local/bin/inception-backup"]
CMD ["backup"]
