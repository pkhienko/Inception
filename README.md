*This project has been created as part of the 42 curriculum by pkhienko.*

# Inception

WordPress infrastructure built with Docker from scratch for the 42Bangkok
curriculum.

## Description

Inception is a small web infrastructure project built with Docker Compose. It
runs WordPress behind an HTTPS NGINX reverse proxy, uses MariaDB as the
database, and stores application data in persistent host volumes.

The project focuses on containerization, Linux service configuration, private
networking, persistent storage, and secret management. Instead of using a
ready-made WordPress stack, each service is built from a custom Debian-based
Docker image.

## Design Choices

- Custom Docker images for each service.
- Docker Compose orchestration for NGINX, WordPress/PHP-FPM, and MariaDB.
- HTTPS access through NGINX as the only public entry point.
- Private Docker network for container-to-container communication.
- Persistent volumes for WordPress files and database data.
- Runtime configuration separated from source code.

| Comparison | Project design |
| --- | --- |
| Virtual machines and Docker | The VM boots its own Linux kernel. Docker services share that kernel while running in separate containers. |
| Secrets and environment variables | `.env` supplies configuration such as usernames and the domain. Docker secrets mount the passwords and WordPress authentication seed as files for the services that need them. |
| Docker networks and host networking | The Compose bridge lets services resolve one another by name and publish selected ports. Host networking shares the host network namespace with a container. |
| Docker volumes and bind mounts | Docker manages two named volumes for MariaDB and WordPress. The local driver backs those volumes with directories under `/home/pkhienko/data`. A direct bind mount would specify the host path in the service's mount definition. |

## Tech Stack

| Area | Technology |
| --- | --- |
| Containerization | Docker, Docker Compose |
| Base image | Debian Bookworm |
| Web server | NGINX |
| Application | WordPress, PHP 8.2 FPM |
| Database | MariaDB, Adminer |
| Caching | Redis |
| File transfer | vsftpd (passive FTP) |
| Traffic analytics | GoAccess (real-time HTML + WebSocket) |
| Security | HTTPS (TLS 1.2 / 1.3), Docker secrets |
| Automation | Makefile, Bash, WP-CLI |

## Architecture

### Mandatory stack

NGINX publishes port 443 on the VM. It serves static files from
the shared WordPress volume and forwards PHP requests to PHP-FPM. Solid arrows
show network requests. Dotted lines show file and secret mounts.

```mermaid
flowchart TB
    client["Browser<br/>pkhienko.42.fr"]
    subgraph bridge["Inception"]
        nginx["NGINX<br/>TLS 1.2 / 1.3"]
        wp["WordPress<br/>PHP-FPM"]
        db["MariaDB"]
        nginx -->|FastCGI · 9000| wp
        wp -->|SQL · 3306| db
    end
    client -->|HTTPS · 443| nginx
    files[("wordpress_volume<br/>/home/pkhienko/data/wordpress")]
    data[("database_volume<br/>/home/pkhienko/data/mariadb")]
    secrets["Docker secrets<br/>Mounted under /run/secrets"]
    nginx -.- files
    wp -.- files
    db -.- data
    secrets -.-> wp
    secrets -.-> db

    classDef storage fill:#e0f2fe,stroke:#0369a1,color:#0c4a6e
    classDef config fill:#fef3c7,stroke:#b45309,color:#78350f
    class files,data storage
    class secrets config
```

NGINX and WordPress mount `wordpress_volume` at `/var/www/html`. MariaDB
mounts `database_volume` at `/var/lib/mysql`. MariaDB and WordPress both receive
`db_pwd`. MariaDB also receives `db_root_pwd`. WordPress receives
`wp_admin_pwd`, `wp_user_pwd`, and `wp_auth_seed`.

### Full stack with bonuses

`make` starts eight long-running services. Green boxes mark the five
bonus services.

NGINX serves WordPress at `pkhienko.42.fr`, the fan at `fan.pkhienko.42.fr`,
Adminer at `adminer.pkhienko.42.fr` and GoAccess at `goaccess.pkhienko.42.fr`.
FTP clients connect directly to the VM's loopback address by default.

```mermaid
flowchart LR
    browser["Browser"]
    client["FTP client in the VM<br/>127.0.0.1"]
    nginx["NGINX"]
    fan["Fan page<br/>static"]
    wp["WordPress<br/>PHP-FPM"]
    adminer["Adminer<br/>PHP-FPM"]
    ftp["FTP · vsftpd<br/>uploads"]
    db["MariaDB<br/>SQL 3306"]
    goaccess["GoAccess<br/>WebSocket 7890"]
    nginx -->|HTTP 8080| fan
    nginx -->|FastCGI 9000| wp
    nginx -->|FastCGI 9000| adminer
    wp --> db
    adminer --> db
    nginx -->|WebSocket| goaccess
    redis["Redis · 6379<br/>cache_network"]
    browser -->|HTTPS 443| nginx
    client -->|FTP 21<br/>Passive 21100–21104| ftp
    wp --> redis
    files[("wordpress_volume")]
    data[("database_volume")]
    logs[("nginx_logs")]
    report[("goaccess_report")]
    nginx -.- files
    wp -.- files
    ftp -.- files
    nginx -.-> logs
    logs -.-> goaccess
    goaccess -.-> report
    report -.-> nginx
    db -.- data

    classDef storage fill:#e0f2fe,stroke:#0369a1,color:#0c4a6e
    classDef bonus fill:#dcfce7,stroke:#15803d,color:#14532d
    class files,data,logs,report storage
    class fan,adminer,ftp,redis,goaccess bonus
```

All services except Redis join the `Inception` bridge. WordPress also joins
`cache_network`, an isolated bridge shared only with Redis.
FTP uses `ftp_pwd` and writes to the shared uploads directory.

GoAccess reads the NGINX access log and writes an HTML traffic report.
NGINX uses `goaccess_pwd` to protect both the HTTPS report and the live
WebSocket updates at `/ws`.

## Main Components

- `srcs/requirements/nginx`: HTTPS reverse proxy with a generated self-signed
  TLS 1.2/1.3 certificate and virtual hosts for WordPress and bonus web services.
- `srcs/requirements/wordpress`: PHP-FPM runtime with WordPress core included in
  the image. WP-CLI installs the site, creates the author and enables Redis object
  caching.
- `srcs/requirements/mariadb`: database container that bootstraps the WordPress
  database, user, and privileges on first run.
- `srcs/requirements/bonus/redis`: in-memory object cache on the isolated
  `cache_network`. WordPress runs `wordpress/tools/setup_redis.sh` to install the plugin.
- `srcs/requirements/bonus/ftp`: `vsftpd` server exposing the WordPress uploads
  directory (`wp-content/uploads/ftp`) over passive FTP.
- `srcs/requirements/bonus/static`: standalone NGINX container serving the
  single-file static fan page (HTML/CSS/JS, no PHP).
- `srcs/requirements/bonus/adminer`: PHP-FPM container serving Adminer for
  browser-based MariaDB administration.
- `srcs/requirements/bonus/goaccess`: real-time NGINX access log analyzer
  serving an HTML report and WebSocket feed behind HTTP Basic Auth.
- `srcs/requirements/tools/init_config.sh`: idempotent generator for local
  secret files under `secrets/`.
- `srcs/docker-compose.yml` and `srcs/docker-compose.bonus.yml`: service,
  network, volume, and secret definitions. All four virtual hosts are defined
  in `srcs/requirements/nginx/conf/default`.
- `Makefile`: commands for initializing, starting, inspecting, stopping,
  cleaning, and rebuilding the stack.

## Instructions

Install Docker Engine 28 or newer, Compose v2, Buildx, Make, Bash, and OpenSSL in a Linux VM.
For setup and verification commands, see [Developer documentation](DEV_DOC.md).

On a fresh checkout, create `srcs/.env` from the repository root and review
its settings before running `make`. Skip the copy if the file already exists.

```sh
cp srcs/.env.example srcs/.env
make
```

The Makefile provides these commands.

```sh
make up      # build and start containers
make down    # remove containers and networks
make clean   # remove containers, networks, and Docker volumes
make fclean  # remove containers, volumes, images, cache, and local data
make re      # full rebuild
```

The first run generates passwords and a WordPress authentication seed in the
ignored `secrets/` directory. It prints newly generated account passwords.
Later runs reuse the existing secrets. For site access and account management,
see [User documentation](USER_DOC.md).

## Bonus Services

`make` starts the fan page, Adminer, Redis, FTP, and GoAccess alongside the main stack.

For a browser running in the Ubuntu VM, add these names to `/etc/hosts`.

```text
127.0.0.1 pkhienko.42.fr fan.pkhienko.42.fr adminer.pkhienko.42.fr goaccess.pkhienko.42.fr
```

- Open `https://fan.pkhienko.42.fr/` for the static fan page. Press `0` to
  turn the fan off or `1` through `3` to change its speed. The page is a
  single HTML file with its styles and script inline.
- Open `https://adminer.pkhienko.42.fr/` for Adminer. Use `mariadb` as the
  server, the `DB_USER` and `DB_NAME` values from `srcs/.env`, and the
  password in `secrets/db_pwd.txt`.
- Redis caches WordPress objects on a private Docker network. Run `make redis`
  to check the connection and cache counters before and after reloading a post.
- Connect to the FTP server inside the VM at `127.0.0.1:21` as
  `FTP_USER` (default `inceptionftp`) using `secrets/ftp_pwd.txt`. Upload files to `/files`.
  The same files are available over HTTPS at `/wp-content/uploads/ftp/files/`
  on the WordPress domain.
- Open [GoAccess](https://goaccess.pkhienko.42.fr/) as `viewer` using
  `secrets/goaccess_pwd.txt`. Open the fan page in another tab and watch
  the request count change.

Use `make down` to stop the stack and `make` to start it again.

<details>
<summary>Technical Details</summary>

## Service Details

### NGINX

- Listens on port `443`.
- Serves WordPress from `/var/www/html`.
- Generates a self-signed TLS certificate with OpenSSL.
- Forwards PHP requests to the WordPress container on port `9000`.

### WordPress / PHP-FPM

- Copies the bundled WordPress core into an empty site volume on first start.
- Applies the project `wp-config.php` template and loads authentication secrets.
- Waits until MariaDB is reachable before installation.
- Installs WordPress and creates the admin/user accounts with WP-CLI.
- Runs `php-fpm8.2` in the foreground.

### MariaDB

- Initializes `/var/lib/mysql` on first run.
- Creates the WordPress database and database user.
- Grants the required privileges.
- Stores database files in a persistent host volume.

## Runtime Flow

1. `make up` runs the init script to create missing secret files.
2. Make creates the host directories for WordPress and MariaDB data.
3. Docker Compose loads both Compose files and builds the eight service images.
4. MariaDB initializes the database if needed.
5. WordPress waits for Redis and MariaDB, installs the site if needed, and enables object caching.
6. NGINX serves WordPress, the fan page, Adminer, and the GoAccess report over HTTPS.
7. GoAccess reads the NGINX log. FTP starts after the WordPress health check passes.

</details>

## Resources

- [Docker Docs](https://docs.docker.com/reference/dockerfile/)
- [Docker Compose Docs](https://docs.docker.com/reference/compose-file/)
- [NGINX Docs](https://nginx.org/en/docs/)
- [WordPress CLI Docs](https://developer.wordpress.org/cli/commands/)
- [MariaDB Docs](https://mariadb.com/docs/server)
- [Redis Docs](https://redis.io/docs/)
- [Adminer Docs](https://www.adminer.org/)
- [vsftpd Manual](https://security.appspot.com/vsftpd/vsftpd_conf.html)
- [GoAccess Manual](https://goaccess.io/man)

AI assistance was used to compare the repository with the subject, develop the
Makefile commands, improve service startup and secret handling, implement the
fan page, FTP, GoAccess, and bonus integration, draft documentation, and run Docker
and browser tests.
