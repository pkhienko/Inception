FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends vsftpd && \
    rm -rf /var/lib/apt/lists/*

RUN printf '%s\n' /usr/sbin/nologin >> /etc/shells && \
    install -d -m 0555 /var/run/vsftpd/empty

COPY conf/vsftpd.conf /etc/vsftpd.conf
COPY tools/setup_ftp.sh /usr/local/bin/setup_ftp.sh

RUN chmod +x /usr/local/bin/setup_ftp.sh

ENTRYPOINT ["/usr/local/bin/setup_ftp.sh"]
