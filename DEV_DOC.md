# Developer Documentation

## Set up the VM

Use a Linux VM with the `pkhienko` account and permission to run Docker.
Install Docker Engine, the Compose and Buildx plugins, Git, Make, Bash, and
OpenSSL. See the [Docker installation guide for Ubuntu](https://docs.docker.com/engine/install/ubuntu/).

Clone or copy the repository into the VM. Set the hostnames listed in the
[user documentation](USER_DOC.md) on the computer that will open the site.
Use the VM address reachable from that computer.

```sh
test -f srcs/.env || cp srcs/.env.example srcs/.env
make init
make config
```

Set environment values in `srcs/.env`. On a new WordPress database, choose two
distinct WordPress usernames and keep `admin` out of the administrator name.
`make init` creates the two host data directories and generates the missing
passwords and authentication seed. The files are ignored by Git. Keep the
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
MariaDB, the static fan page, Adminer, Redis, and FTP. Each service builds
from its own Dockerfile. `make backup` builds and runs Restic on demand.

The WordPress entrypoint applies the repository's `wp-config.php` template
at startup. Put permanent configuration changes in the template or
`srcs/.env`. The container copies the database password and authentication
seed into `/run/inception` with access for the PHP-FPM group. Replacing the old
fixed authentication keys with this seed signs existing WordPress sessions out
once on upgrade.

## FTP and backup

The FTP container mounts `wordpress_volume` at `/srv/wordpress` and starts
after WordPress becomes healthy. The `inceptionftp` account is confined to
`wp-content/uploads/ftp` and can write to its `files` subdirectory. NGINX
serves those uploads as downloads and blocks PHP in that directory.

By default FTP binds to the VM loopback on port `21` and passive ports
`21100–21104`. To connect from outside the VM, set `FTP_BIND_IP` in
`srcs/.env` to a VM IPv4 address reachable by the client, then run
`make` again. Use a trusted network for plain FTP.

The `backup` Compose service runs on demand under the `maintenance` profile.
It has read-only access to the WordPress volume and connects to MariaDB over
the Compose network. It uses `mariadb-dump --single-transaction` and saves
the dump with the WordPress files in the `backup_volume` Restic repository.
There are no published backup ports.

```sh
make backup
make backup-list
make backup-restore SNAPSHOT=latest
```

The restore command exports to a private archive in Git-ignored `restore/`.
It neither imports into MariaDB nor overwrites the mounted WordPress volume.
Verify a snapshot by importing its SQL dump into a disposable database and
checking that the archive contains the corresponding media files.

## Storage and persistence

| Data | Host directory | Container path |
| --- | --- | --- |
| MariaDB | `/home/pkhienko/data/mariadb` | `/var/lib/mysql` |
| WordPress files | `/home/pkhienko/data/wordpress` | `/var/www/html` |

Compose declares two named volumes for the site and a third for Restic. The local driver binds the two site volumes to their host directories. These commands list and inspect the volume objects.

```sh
docker compose -f srcs/docker-compose.yml -f srcs/docker-compose.bonus.yml --profile maintenance volumes
docker volume ls --filter label=com.docker.compose.project=srcs
docker volume inspect srcs_database_volume srcs_wordpress_volume
```

The example volume names assume Compose's default project name, `srcs`.

- `make stop` stops containers and keeps their definitions.
- `make down` removes the containers and network. The site data persists.
- `make clean` also removes the Compose volumes. The bind-backed host
  directories retain their data. The Docker-managed Restic repository is removed.
- `make fclean` also deletes the two host data directories and prunes unused
  Docker and Buildx build cache. `make re` runs this cleanup before rebuilding.

To verify persistence, create a draft and upload a small image, run
`make down` followed by `make`, and check both in the WordPress dashboard.
Use a fresh test installation to verify the first install separately.
Keep Restic exports and the repository password separate from project cleanup.
