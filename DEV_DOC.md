# Developer Documentation

## Set up the VM

Use a Linux VM with the `pkhienko` account and permission to run Docker.
Install Docker Engine 28 or newer, the Compose v2 and Buildx plugins, Git, Make, Bash, and
OpenSSL. See the [Docker installation guide for Ubuntu](https://docs.docker.com/engine/install/ubuntu/).

Clone or copy the repository into the VM. Set the hostnames listed in the
[user documentation](USER_DOC.md) on the computer that will open the site.
Use the VM address reachable from that computer.

Create `srcs/.env` manually on a fresh checkout. Skip the copy if it already exists.

```sh
cp srcs/.env.example srcs/.env
make init
make config
```

Set environment values in `srcs/.env`. On a new WordPress database, choose two
distinct WordPress usernames and keep `admin` out of the administrator name.
`make init` creates the two host data directories and generates the missing
passwords. The files are ignored by Git. Keep the
secrets that correspond to an existing database.

## Build and run

```sh
make
make ps
make logs SERVICE=nginx TAIL=50
make shell SERVICE=wordpress
```

After `make init`, use this command to build and start the stack directly with Compose.

```sh
docker compose -f srcs/docker-compose.yml -f srcs/docker-compose.bonus.yml up -d --build
```

`make` and `make up` load both Compose files and start NGINX, WordPress,
MariaDB, the static fan page, Adminer, Redis, FTP, and GoAccess.
Each service builds from its own Dockerfile. Use `make redis` to check Redis
and the WordPress plugin, then compare cache counters across page loads.

The NGINX image copies `srcs/requirements/nginx/conf/default` to
`/etc/nginx/nginx.conf`. Its `http` block sets TLS 1.2 and 1.3 for all four
virtual hosts. At startup, `setup_nginx.sh` calls `generate_ssl.sh` to create or reuse the certificate.
To change the fan port, update both
`static:8080` there and `listen 8080` in
`srcs/requirements/bonus/static/conf/default`, then run `make`.
The bonus Compose file sets `WP_REDIS_HOST` so the WordPress entrypoint
calls `srcs/requirements/wordpress/tools/setup_redis.sh`.

The Redis and WordPress Dockerfiles define their health checks. Compose
waits for Redis before starting WordPress and for WordPress before starting FTP.

The WordPress image downloads the core release selected by `WP_VERSION`
at build time. A new installation copies those files to the site volume.
Rebuilding the image leaves an existing installation in place. The first
start needs Internet access to install the Redis plugin.
The WordPress health check allows five minutes for setup before counting
failures. FTP starts as soon as PHP-FPM accepts connections. If FTP stays
in the Created state, check `make logs SERVICE=wordpress` and run `make`
again after resolving the startup problem.

The eight long-running services use `restart: unless-stopped`. Docker starts
them again after a daemon restart if they were running. Services stopped
with `make stop` stay stopped until you start them with `make`.

On first start, MariaDB creates its system tables and runs the setup SQL
in the foreground with `mariadbd --bootstrap`. The entrypoint writes
`/var/lib/mysql/.inception-initialized` after successful setup, then runs
`exec mariadbd`. Later starts reuse the database and skip the setup SQL
when that marker exists.

After MariaDB accepts connections, WP-CLI creates `wp-config.php` with the
database credentials and random authentication keys and salts. The file stays
on the WordPress volume with mode `0640` and owner `root:www-data`. Protect
backups of this volume like passwords. NGINX blocks direct access to the file.

The entrypoint keeps any existing `wp-config.php`. If your file still reads
secrets from `/run/inception/`, run `make down` and move that file from
`/home/pkhienko/data/wordpress/` to a private backup outside the web root.
Run `make` to generate a new file, then reapply any custom settings.
This signs users out once. Changing database settings
in `srcs/.env` or secrets alone does not update the saved credentials.
The Redis settings still follow `WP_REDIS_HOST` at runtime.

## FTP

The FTP container mounts `wordpress_volume` at `/srv/wordpress` and starts
after WordPress becomes healthy. The entrypoint creates `FTP_USER` from
`srcs/.env` (default `inceptionftp`) and sets its password from `ftp_pwd`.
Use a lowercase login starting with a letter or underscore, up to 32 characters.
Digits and hyphens are allowed after the first character. The account is confined to
`wp-content/uploads/ftp` and can write to its `files` subdirectory. NGINX
serves those uploads as downloads and blocks PHP in that directory.

By default FTP binds to the VM loopback on port `21` and passive ports
`21100–21104`. To connect from outside the VM, set `FTP_BIND_IP` in
`srcs/.env` to a VM IPv4 address reachable by the client, then run
`make` again. Use a trusted network for plain FTP.

## GoAccess

Add `goaccess.pkhienko.42.fr` to the browser machine's hosts file.
The NGINX entrypoint creates an HTTP Basic Auth password hash from
`goaccess_pwd` for `viewer`. The same login protects the HTML and `/ws`.

1. NGINX writes combined access logs to `nginx_logs`. The dashboard disables
   its own access log so its requests do not inflate traffic figures.
2. GoAccess reads `/logs/access.log` through a read-only mount and writes
   `/report/index.html` to `goaccess_report`.
3. NGINX reads that report and proxies WebSocket upgrades from `/ws` on
   HTTPS port 443 to `goaccess:7890` on the Compose network.

Open the dashboard and request a missing file from the fan page to see a
404 in the report. Use `make logs SERVICE=goaccess` to check the parser.
The site names are fixed for the `pkhienko` login. If you change `DOMAIN_NAME`,
update the hosts file, the NGINX server names in `nginx/conf/default`,
and both GoAccess URL options in its Dockerfile. Update the WordPress site
URLs separately for an existing installation.

## Storage and persistence

| Data | Host directory | Container path |
| --- | --- | --- |
| MariaDB | `/home/pkhienko/data/mariadb` | `/var/lib/mysql` |
| WordPress files | `/home/pkhienko/data/wordpress` | `/var/www/html` |

The local driver binds the two site volumes to their host directories.
Docker manages two additional volumes for NGINX logs and the GoAccess report.

```sh
docker compose -f srcs/docker-compose.yml -f srcs/docker-compose.bonus.yml volumes
docker volume ls --filter label=com.docker.compose.project=srcs
docker volume inspect srcs_database_volume srcs_wordpress_volume
```

The example volume names assume Compose's default project name, `srcs`.

- `make stop` stops containers and keeps their definitions.
- `make down` removes the containers and networks. The site data persists.
- `make clean` also removes the Compose volumes. The bind-backed host
  directories retain their data. Docker removes the access logs and report.
- `make fclean` also deletes the two host data directories and prunes unused
  Docker and Buildx build cache across projects on this machine. `make re` runs this cleanup before rebuilding.

To verify persistence, create a draft and upload a small image, run
`make down` followed by `make`, and check both in the WordPress dashboard.
Use a fresh test installation to verify the first install separately.
