FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends goaccess && \
    rm -rf /var/lib/apt/lists/*

CMD ["goaccess", "/logs/access.log", "--log-format=COMBINED", \
     "--no-query-string", "--real-time-html", "--port=7890", \
     "--origin=https://goaccess.pkhienko.42.fr", \
     "--ws-url=wss://goaccess.pkhienko.42.fr:443/ws", "-o", "/report/index.html"]
