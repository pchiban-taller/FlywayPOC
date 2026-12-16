#!/bin/bash
# Backs up the POCBank databases to backups/<timestamp>/POCBank_<env>.bak, next to this script.
#   ./backup.sh             dev, qa and prod
#   ./backup.sh prod        only the environments named
# Backups are COPY_ONLY: they do not change the databases or any backup chain.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
set -a; source "$here/.env"; set +a
sql() { local c=$1; shift; docker exec "$c" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SA_PASSWORD" -b "$@"; }

[ $# -eq 0 ] && set -- dev qa prod
for env in "$@"; do
  case "$env" in dev|qa|prod) ;; *) echo "Unknown environment '$env': use dev, qa or prod." >&2; exit 1 ;; esac
done

dest="$here/backups/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$dest"

for env in "$@"; do
  c="pocbank-$env"; db="POCBank_$env"; bak="/var/opt/mssql/backup/$db.bak"
  echo "Backing up $db ($c)..."
  docker exec "$c" mkdir -p /var/opt/mssql/backup
  sql "$c" -o /dev/null -Q "BACKUP DATABASE [$db] TO DISK = N'$bak' WITH COPY_ONLY, INIT, FORMAT, CHECKSUM"
  docker cp -q "$c:$bak" "$dest/$db.bak"
  docker exec "$c" rm -f "$bak"
done

echo "Done: $dest"
ls -lh "$dest"
