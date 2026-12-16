#!/bin/bash
# Creates $DB_NAME on $DB_HOST and loads 00-existing-database.sql, only if the database is new.
set -euo pipefail

SQLCMD=(/opt/mssql-tools18/bin/sqlcmd -C -S "$DB_HOST" -U sa -P "$SA_PASSWORD" -b)

exists=$("${SQLCMD[@]}" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = '$DB_NAME'")
if [ "$exists" = "1" ]; then
  echo "$DB_NAME already exists on $DB_HOST: nothing to do."
  exit 0
fi

echo "Creating $DB_NAME on $DB_HOST..."
"${SQLCMD[@]}" -Q "CREATE DATABASE [$DB_NAME]"
if ! "${SQLCMD[@]}" -d "$DB_NAME" -i /scripts/00-existing-database.sql; then
  echo "Loading the script failed: dropping $DB_NAME so the next run starts clean." >&2
  "${SQLCMD[@]}" -Q "ALTER DATABASE [$DB_NAME] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$DB_NAME]"
  exit 1
fi
echo "$DB_NAME is ready on $DB_HOST."
