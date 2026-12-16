# POCBank: Flyway POC

Flyway Community (OSS 13.13.0) versioning the POCBank database across dev, qa and prod.
Part of the Flyway vs Liquibase comparison; notes per exercise are in [NOTES.md](NOTES.md).

## Run it from scratch

Needs only Docker: Flyway runs from the `flyway/flyway` image, so nothing is installed locally.

1. Start the three SQL Server containers; each loads `00-existing-database.sql` on first start:

   ```bash
   cd ../docker
   cp .env.example .env        # then set SA_PASSWORD
   docker compose up -d
   ```

2. Run Flyway from this folder. `dev` is the default environment:

   ```bash
   ./flyway.sh info
   ./flyway.sh migrate -environment=qa
   ```

| Environment | Container | Database | From the host (SSMS, Azure Data Studio) |
|---|---|---|---|
| dev | `pocbank-dev` | `POCBank_dev` | `127.0.0.1,14331` |
| qa | `pocbank-qa` | `POCBank_qa` | `127.0.0.1,14332` |
| prod | `pocbank-prod` | `POCBank_prod` | `127.0.0.1,14333` |

## Layout

- `flyway.toml`: project config, one `[environments.*]` block per database. The password is read from
  `SA_PASSWORD`, never stored here.
- `flyway.sh`: runs the Flyway image on the Compose network, with this folder as the working directory.
- `migrations/`: the SQL migrations (`V<version>__<description>.sql`, repeatable `R__<description>.sql`).
- `exercises/`: the migrations for each exercise of the plan, staged step by step: see [exercises/README.md](exercises/README.md).
