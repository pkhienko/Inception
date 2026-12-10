#!/bin/sh
set -eu
umask 077

case "${1:-backup}" in
    backup)
        : "${DB_HOST:?}" "${DB_NAME:?}" "${DB_USER:?}"
        if [ ! -f /source/wordpress/wp-settings.php ]; then
            echo 'WordPress files are missing. Start WordPress before making a backup.' >&2
            exit 1
        fi

        mkdir -p /work
        MYSQL_PWD=$(cat /run/secrets/db_pwd) mariadb-dump \
            --host="$DB_HOST" --user="$DB_USER" --single-transaction --quick \
            -- "$DB_NAME" > /work/wordpress.sql

        (
            flock -x 9
            if [ ! -f "$RESTIC_REPOSITORY/config" ]; then
                restic init
            fi
        ) 9<"$RESTIC_REPOSITORY"

        exec restic backup --host inception /source/wordpress /work/wordpress.sql
        ;;
    snapshots)
        exec restic snapshots
        ;;
    restore)
        restic restore --target /restore -- "${2:-latest}" >&2
        exec tar -czf - -C /restore/source wordpress -C /restore/work wordpress.sql
        ;;
    *)
        echo 'Usage: inception-backup {backup|snapshots|restore [snapshot]}' >&2
        exit 2
        ;;
esac
