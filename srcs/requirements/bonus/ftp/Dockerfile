FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends vsftpd && \
    rm -rf /var/lib/apt/lists/*

RUN useradd --system --gid www-data --no-create-home \
        --home-dir /srv/wordpress/wp-content/uploads/ftp \
        --shell /usr/sbin/nologin inceptionftp && \
    printf '%s\n' /usr/sbin/nologin >> /etc/shells && \
    printf '%s\n' inceptionftp > /etc/vsftpd.users && \
    install -d -m 0555 /var/run/vsftpd/empty

COPY conf/vsftpd.conf /etc/vsftpd.conf
COPY tools/setup_ftp.sh /usr/local/bin/setup_ftp.sh

ENTRYPOINT ["bash", "/usr/local/bin/setup_ftp.sh"]
