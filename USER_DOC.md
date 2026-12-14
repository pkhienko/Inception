# User Documentation

## Services

NGINX serves the site over HTTPS. WordPress provides the website and the
administration panel, and MariaDB stores posts, user accounts, and settings.
The stack also includes a static fan page, Adminer for database administration,
Redis for WordPress object caching, FTP for file transfers, and Restic backups.

## Start and stop

From the repository root in the Ubuntu VM, create the configuration file
on a fresh checkout and start the stack.

```sh
test -f srcs/.env || cp srcs/.env.example srcs/.env
make
```

`make` starts all seven long-running services. Use `make down` to stop the
stack and keep the site's data for the next start.

## Open the site and sign in

When browsing inside the VM, add this entry to its `/etc/hosts`.

```text
127.0.0.1 pkhienko.42.fr fan.pkhienko.42.fr adminer.pkhienko.42.fr
```

Open the [WordPress site](https://pkhienko.42.fr/) or the
[administration panel](https://pkhienko.42.fr/wp-admin/). NGINX uses a local
self-signed certificate, so the browser can show a trust warning. The bonus
pages are [the fan](https://fan.pkhienko.42.fr/) and
[Adminer](https://adminer.pkhienko.42.fr/).

## Credentials

| Account | Username | Password file |
| --- | --- | --- |
| WordPress administrator | `WP_ADMIN_USER` in `srcs/.env` | `secrets/wp_admin_pwd.txt` |
| WordPress author | `WP_USER` in `srcs/.env` | `secrets/wp_user_pwd.txt` |
| MariaDB application user | `DB_USER` in `srcs/.env` | `secrets/db_pwd.txt` |
| MariaDB administrator | `root` | `secrets/db_root_pwd.txt` |

For Adminer, select MariaDB with server `mariadb`, the application user,
and the database named by `DB_NAME`. The WordPress authentication seed in
`secrets/wp_auth_seed.txt` is managed by the stack and has no login form.

Change an existing WordPress password from the user's profile in the
administration panel and update the local password file for your records.
For MariaDB, coordinate the database account change with its secret file
and recreate the affected containers. Keep credential files out of Git.

## Use FTP

Use a passive-mode FTP client in the VM to connect to
`127.0.0.1` on port `21` with username `inceptionftp` and the password in
`secrets/ftp_pwd.txt`. Upload to the `/files` directory. For example, with a
local `hello.txt` file, curl prompts for the password.

```sh
curl --user inceptionftp --upload-file hello.txt ftp://127.0.0.1/files/hello.txt
curl -k https://pkhienko.42.fr/wp-content/uploads/ftp/files/hello.txt
```

FTP sends credentials in cleartext, so the default bind address confines it to
the VM.

## Back up and recover the site

After starting the stack with `make`, use these commands to create, list, and export snapshots.

```sh
make backup
make backup-list
make backup-restore SNAPSHOT=latest
```

`make backup` creates an encrypted snapshot. Save `secrets/restic_pwd.txt`
separately so you can unlock the repository again. To export an older
snapshot, replace `latest` with its ID from `make backup-list`.

The exported archive contains a `wordpress.sql` dump and a `wordpress/`
directory. It goes into `restore/` and leaves the running site untouched.
For a full recovery, import the dump into an empty MariaDB database and
restore the files to an empty WordPress volume in a recovery stack. Keep
the original `srcs/.env` and `secrets/` available for that stack.

The local Restic repository is removed by `make clean` and `make fclean`.
Keep an export or repository copy on separate storage for recovery from VM
or disk loss.

## Check service health

```sh
make ps
make logs SERVICE=wordpress TAIL=30
make logs SERVICE=mariadb TAIL=30
curl -kI https://pkhienko.42.fr/
```

Seven containers should be running. The homepage should
respond over HTTPS once the first installation completes.
