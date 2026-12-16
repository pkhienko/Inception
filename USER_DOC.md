# User Documentation

## Services

NGINX serves the site over HTTPS. WordPress provides the website and the
administration panel, and MariaDB stores posts, user accounts, and settings.
The stack also includes a static fan page, Adminer for database administration,
Redis for WordPress object caching, FTP for file transfers, and GoAccess traffic reports.

## Start and stop

From the repository root in the Ubuntu VM, copy the example once before
the first start. If you already have `srcs/.env`, run only `make`.

```sh
cp srcs/.env.example srcs/.env
make
```

`make` prints newly generated account passwords and starts all eight services.
Use `make down` to stop the
stack and keep the site's data for the next start.

## Open the site and sign in

When browsing inside the VM, add this entry to its `/etc/hosts`.

```text
127.0.0.1 pkhienko.42.fr fan.pkhienko.42.fr adminer.pkhienko.42.fr goaccess.pkhienko.42.fr
```

Open the [WordPress site](https://pkhienko.42.fr/) or the
[administration panel](https://pkhienko.42.fr/wp-admin/). NGINX uses a local
self-signed certificate, so the browser can show a trust warning. The bonus
pages are [the fan](https://fan.pkhienko.42.fr/),
[Adminer](https://adminer.pkhienko.42.fr/), and
[GoAccess](https://goaccess.pkhienko.42.fr/).

## Credentials

| Account | Username | Password file |
| --- | --- | --- |
| WordPress administrator | `WP_ADMIN_USER` in `srcs/.env` | `secrets/wp_admin_pwd.txt` |
| WordPress author | `WP_USER` in `srcs/.env` | `secrets/wp_user_pwd.txt` |
| MariaDB application user | `DB_USER` in `srcs/.env` | `secrets/db_pwd.txt` |
| MariaDB administrator | `root` | `secrets/db_root_pwd.txt` |
| FTP | `FTP_USER` in `srcs/.env` (default `inceptionftp`) | `secrets/ftp_pwd.txt` |
| GoAccess | `viewer` | `secrets/goaccess_pwd.txt` |

For Adminer, select MariaDB with server `mariadb`, the application user,
and the database named by `DB_NAME`. Keep backups of the WordPress volume
private because `wp-config.php` contains the database password and login keys.

Change an existing WordPress password from the user's profile in the
administration panel and update the local password file for your records.
When changing the MariaDB application password, update the database account,
`secrets/db_pwd.txt` and `DB_PASSWORD` in the saved `wp-config.php` together.
Recreate the affected containers and keep credential files out of Git.

## Use FTP

In the Ubuntu VM, create a test file and connect to port 21 in passive mode.

```sh
echo "Hello from FTP" > hello.txt
ftp -p 127.0.0.1
```

At the login prompts, enter `FTP_USER` from `srcs/.env` (default
`inceptionftp`) and the password from `secrets/ftp_pwd.txt`.
At the `ftp>` prompt, upload the file to the writable directory, list
its contents and download a copy.

```text
cd /files
put hello.txt
ls
get hello.txt downloaded.txt
bye
```

Back in the VM shell, run `cat downloaded.txt`. It should print
`Hello from FTP`. You can also [download hello.txt through NGINX](https://pkhienko.42.fr/wp-content/uploads/ftp/files/hello.txt)
to verify that FTP and WordPress share the same volume.

FTP sends credentials in cleartext, so the default bind address confines it to
the VM.

## View live traffic

Open [GoAccess](https://goaccess.pkhienko.42.fr/) and sign in as `viewer`
with the password in `secrets/goaccess_pwd.txt`. Leave the dashboard open
and visit WordPress or reload the fan page in another tab. Check the request
totals, requested URLs and HTTP status codes. Dashboard visits are excluded.

## Check service health

```sh
make ps
make logs SERVICE=wordpress TAIL=30
make logs SERVICE=mariadb TAIL=30
make redis
make logs SERVICE=goaccess
curl -kI https://pkhienko.42.fr/
```

Expect eight running containers, a Redis `PONG` and a connected WordPress
object cache. The homepage should respond over HTTPS once installation
completes. Run `make redis` before and after refreshing a post. An increase
in `keyspace_hits` means Redis served more requests from its cache.
