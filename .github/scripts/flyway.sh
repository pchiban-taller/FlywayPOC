#!/bin/bash
# Runs Flyway Community (Docker image) for CI on flyway/migrations only.
#   DB_NAME=POCBank_ci DB_PASSWORD=... .github/scripts/flyway.sh migrate
#
# It does not load flyway/flyway.toml: Flyway Desktop wrote errorOverrides there, and the OSS CLI refuses
# to run while that setting is present ("Flyway Redgate Edition Required"). The migration settings of
# flyway.toml are repeated below as flags instead; keep the two in step.
set -euo pipefail

: "${DB_NAME:?Set DB_NAME}"
: "${DB_PASSWORD:?Set DB_PASSWORD}"
DB_HOST="${DB_HOST:-localhost}"            # the job's service container, published on the runner
DB_PORT="${DB_PORT:-1433}"
DOCKER_NETWORK="${DOCKER_NETWORK:-host}"   # local tests pass the network of their SQL Server container
FLYWAY_IMAGE="${FLYWAY_IMAGE:-flyway/flyway:13.13.0}"

root="$(cd "$(dirname "$0")/../.." && pwd)"

exec docker run --rm --network "$DOCKER_NETWORK" \
  -v "$root/flyway/migrations":/flyway/project/migrations:ro -w /flyway/project \
  "$FLYWAY_IMAGE" \
  -url="jdbc:sqlserver://$DB_HOST:$DB_PORT;databaseName=$DB_NAME;encrypt=true;trustServerCertificate=true" \
  -user=sa -password="$DB_PASSWORD" \
  -locations=filesystem:migrations \
  -defaultSchema=dbo -mixed=true -outOfOrder=true -validateMigrationNaming=true -cleanDisabled=true \
  -skipCheckForUpdate \
  "$@"
