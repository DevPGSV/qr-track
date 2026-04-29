#!/bin/sh
set -eu

db_path="${DB_PATH:-/var/lib/qr-track/db/tuxxin_qr.sqlite}"
logo_dir="${LOGO_DIR:-/var/lib/qr-track/uploads}"
db_dir="$(dirname "$db_path")"

mkdir -p "$db_dir" "$logo_dir"

if [ "$(id -u)" = "0" ]; then
    chown -R www-data:www-data "$db_dir" "$logo_dir"
fi

exec docker-php-entrypoint "$@"
