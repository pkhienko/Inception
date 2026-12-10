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
| Database | MariaDB |
| Security | HTTPS, Docker secrets |
| Automation | Makefile, Bash, WP-CLI |

## Architecture

```text
Browser --> NGINX:443 --> WordPress/PHP-FPM:9000 --> MariaDB:3306
```

Only NGINX exposes a host port (`443`). WordPress/PHP-FPM and MariaDB stay
inside the Docker network and communicate through service names. WordPress
files and MariaDB data are stored outside the containers so the application can
survive rebuilds and container recreation.

## Main Components

- `nginx`: HTTPS reverse proxy with a generated self-signed certificate.
- `wordpress`: PHP-FPM runtime that downloads and installs WordPress with
  WP-CLI.
- `mariadb`: database container that creates the WordPress database, user, and
  privileges on first run.
- `docker-compose.yml`: orchestration for services, networks, volumes, and
  secrets.
- `Makefile`: developer commands for starting, stopping, cleaning, and fully
  rebuilding the stack.

## Instructions

Install Docker Engine, Compose, Buildx, Make, and OpenSSL in a Linux VM.
For setup and verification commands, see [Developer documentation](DEV_DOC.md).

On a fresh checkout, copy the example to `srcs/.env`, review the settings,
then build and start the stack.

```sh
cp srcs/.env.example srcs/.env
make
```

The Makefile provides these commands.

```sh
make up      # build and start containers
make down    # remove containers and the network
make clean   # remove containers, network, and Docker volumes
make fclean  # remove containers, volumes, images, cache, and local data
make re      # full rebuild
```

The first run generates passwords and a WordPress authentication seed in the
ignored `secrets/` directory. It prints newly generated account passwords.
Later runs reuse the existing secrets. For site access and account management,
see [User documentation](USER_DOC.md).

## Bonus Services

Run `make bonus` to start the bonus services alongside the main stack.

For a browser running in the Ubuntu VM, add these names to `/etc/hosts`.

```text
127.0.0.1 pkhienko.42.fr fan.pkhienko.42.fr adminer.pkhienko.42.fr
```

- Open `https://fan.pkhienko.42.fr/` for the static fan page. Press `0` to
  turn the fan off or `1` through `3` to change its speed. The page is a
  single HTML file with its styles and script inline.
- Open `https://adminer.pkhienko.42.fr/` for Adminer. Use `mariadb` as the
  server, the `DB_USER` and `DB_NAME` values from `srcs/.env`, and the
  password in `secrets/db_pwd.txt`.
- Redis caches WordPress objects on a private Docker network. Check the
  connection with `docker compose -f srcs/docker-compose.yml -f
  srcs/docker-compose.bonus.yml exec wordpress wp redis status --allow-root`.

- Connect to the FTP server inside the VM at `127.0.0.1:21` as
  `inceptionftp` using `secrets/ftp_pwd.txt`. Upload files to `/files`.
  The same files are available over HTTPS at `/wp-content/uploads/ftp/files/`
  on the WordPress domain.
- Run `make backup` to create an on-demand Restic snapshot of WordPress files
  and an SQL dump. Use `make backup-list` to list snapshots and
  `make backup-restore SNAPSHOT=latest` to export one to `restore/`.

Use `make down` to stop the stack. Run `make` to start the mandatory
services with the Redis cache disabled.

<details>
<summary>Technical Details</summary>

## Service Details

### NGINX

- Listens on port `443`.
- Serves WordPress from `/var/www/html`.
- Generates a self-signed TLS certificate with OpenSSL.
- Forwards PHP requests to the WordPress container on port `9000`.

### WordPress / PHP-FPM

- Downloads WordPress core if it is missing.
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

1. `make up` creates host directories for WordPress and MariaDB data.
2. The init script creates missing secret files.
3. Docker Compose builds the three custom images.
4. MariaDB initializes the database if needed.
5. WordPress downloads core files if needed, waits for MariaDB, and installs the site.
6. NGINX generates a TLS certificate and exposes the site on HTTPS.

</details>

## Resources

- [Docker Docs](https://docs.docker.com/reference/dockerfile/)
- [Docker Compose Docs](https://docs.docker.com/reference/compose-file/)
- [NGINX Docs](https://nginx.org/en/docs/)
- [WordPress CLI Docs](https://developer.wordpress.org/cli/commands/)
- [MariaDB Docs](https://mariadb.com/docs/server)

AI assistance was used to compare the repository with the subject, develop the
Makefile commands, improve service startup and secret handling, implement the
fan page, FTP, backup service, and bonus integration, draft documentation, and run Docker
and browser tests.
