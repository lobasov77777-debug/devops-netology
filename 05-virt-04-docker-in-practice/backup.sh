#!/usr/bin/env bash
set -euo pipefail
umask 077
cd /opt/shvirtd-example-python
install -d -m 700 /opt/backup
exec 9>/opt/backup/.lock
flock -n 9 || exit 0
dc=(docker compose --env-file .env --env-file .env.local)
db=$("${dc[@]}" ps -q db)
network=$(docker inspect -f '{{range $name, $net := .NetworkSettings.Networks}}{{$name}}{{end}}' "$db")
[[ $network == *_backend ]]
target="/opt/backup/$(date -u +%Y%m%dT%H%M%SZ).sql.gz"
trap 'rm -f -- "$target.part"' EXIT
set -a
source .env
source .env.local
set +a
docker run --rm --network "$network" -e MYSQL_DATABASE -e MYSQL_USER -e MYSQL_PASSWORD \
  --entrypoint sh schnitzler/mysqldump -ec '
    apk add --no-cache mariadb-connector-c >&2
    export MYSQL_PWD="$MYSQL_PASSWORD"
    exec mysqldump --single-transaction --no-tablespaces -h db -u "$MYSQL_USER" "$MYSQL_DATABASE"
  ' | gzip -c > "$target.part"
gzip -t "$target.part"
zgrep -q 'CREATE TABLE' "$target.part"
mv "$target.part" "$target"
echo "$target"
