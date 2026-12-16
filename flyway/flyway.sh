#!/bin/bash
# Runs Flyway Community (Docker image) on this project, against the POCBank containers.
#   ./flyway.sh info                      dev is the default environment
#   ./flyway.sh migrate -environment=qa
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
set -a; source "$here/../docker/.env"; set +a

exec docker run --rm \
  --network flywayliquibasepoc_default \
  -v "$here":/flyway/project -w /flyway/project \
  -e SA_PASSWORD \
  flyway/flyway:13.13.0 "$@"
