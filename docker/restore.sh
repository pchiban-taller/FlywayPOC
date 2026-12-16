#!/bin/bash
# Restores POCBank databases from a folder made by backup.sh. It REPLACES each target database, including
# its flyway_schema_history, so the target ends at the version recorded in the backup.
#   ./restore.sh                        latest backup; dev, qa and prod, each from its own file
#   ./restore.sh qa                     latest backup; only qa
#   ./restore.sh -b backups/20261215-210000 prod
#   ./restore.sh --from prod qa         qa gets prod's backup (exercise 11: refresh QA from production)
#   -y                                  do not ask for confirmation
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
set -a; source "$here/.env"; set +a
sql() { local c=$1; shift; docker exec "$c" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SA_PASSWORD" -b "$@"; }
usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
check_env() { case "$1" in dev|qa|prod) ;; *) echo "Unknown environment '$1': use dev, qa or prod." >&2; exit 1 ;; esac; }

dir=""; from=""; yes=0; targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    -b|--backup) dir="${2:?-b needs a folder}"; shift 2 ;;
    --from)      from="${2:?--from needs dev, qa or prod}"; check_env "$from"; shift 2 ;;
    -y|--yes)    yes=1; shift ;;
    -h|--help)   usage ;;
    -*)          echo "Unknown option '$1'." >&2; usage ;;
    *)           check_env "$1"; targets+=("$1"); shift ;;
  esac
done
[ ${#targets[@]} -eq 0 ] && targets=(dev qa prod)

if [ -z "$dir" ]; then
  dir="$(ls -1d "$here"/backups/*/ 2>/dev/null | sort | tail -n 1)"
  [ -n "$dir" ] || { echo "No backups in $here/backups: run ./backup.sh first." >&2; exit 1; }
fi
dir="${dir%/}"
[ -d "$dir" ] || dir="$here/$dir"
[ -d "$dir" ] || { echo "Backup folder not found: $dir" >&2; exit 1; }

# Check every file before touching any database.
for env in "${targets[@]}"; do
  f="$dir/POCBank_${from:-$env}.bak"
  [ -f "$f" ] || { echo "Missing $f" >&2; exit 1; }
done

echo "Backup: $dir"
for env in "${targets[@]}"; do echo "  POCBank_$env  <-  POCBank_${from:-$env}.bak"; done
if [ $yes -eq 0 ]; then
  read -r -p "This REPLACES the databases above. Continue? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || { echo "Cancelled."; exit 1; }
fi

for env in "${targets[@]}"; do
  c="pocbank-$env"; db="POCBank_$env"; src="POCBank_${from:-$env}"; bak="/var/opt/mssql/backup/$src.bak"
  echo "Restoring $db from $src.bak ($c)..."
  docker exec "$c" mkdir -p /var/opt/mssql/backup
  docker cp -q "$dir/$src.bak" "$c:$bak"
  docker exec -u 0 "$c" chown mssql "$bak"

  # Logical file names inside the backup (they are the source database's).
  files="$(sql "$c" -h -1 -W -s '|' -Q "SET NOCOUNT ON; RESTORE FILELISTONLY FROM DISK = N'$bak'")"
  data="$(awk -F'|' '$3 == "D" { print $1; exit }' <<< "$files")"
  log="$(awk -F'|' '$3 == "L" { print $1; exit }' <<< "$files")"

  if ! sql "$c" -o /dev/null -Q "
      IF DB_ID(N'$db') IS NOT NULL ALTER DATABASE [$db] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
      RESTORE DATABASE [$db] FROM DISK = N'$bak' WITH REPLACE, CHECKSUM,
          MOVE N'$data' TO N'/var/opt/mssql/data/$db.mdf',
          MOVE N'$log'  TO N'/var/opt/mssql/data/${db}_log.ldf';
      ALTER DATABASE [$db] SET MULTI_USER;"; then
    sql "$c" -Q "IF DB_ID(N'$db') IS NOT NULL ALTER DATABASE [$db] SET MULTI_USER;" || true
    docker exec "$c" rm -f "$bak"
    echo "Restoring $db failed." >&2; exit 1
  fi

  # From another environment's backup: give the files this database's logical names again.
  if [ "$data" != "$db" ]; then
    sql "$c" -Q "ALTER DATABASE [$db] MODIFY FILE (NAME = N'$data', NEWNAME = N'$db');
                 ALTER DATABASE [$db] MODIFY FILE (NAME = N'$log',  NEWNAME = N'${db}_log');" -o /dev/null
  fi
  docker exec "$c" rm -f "$bak"
done

echo "Done."
