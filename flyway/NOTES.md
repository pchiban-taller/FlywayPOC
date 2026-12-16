# Notes per exercise

For each exercise: what was done, the commands, time spent, surprises, and any paid feature needed.

## Setup (2026-12-15)

- **Done:** three SQL Server 2022 containers (one per environment, not one container with three
  databases as the plan says), each loaded from `00-existing-database.sql`. Flyway project with one
  environment per database in `flyway.toml`.
- **Commands:** `docker compose up -d` (in `../docker`), then `./flyway.sh info -environment=<dev|qa|prod>`.
- **Tooling:** Flyway OSS 13.13.0 from the `flyway/flyway` Docker image, pinned; no local install, no Java.
  The same image can run in GitHub Actions (exercise 12).
- **Surprises:** none yet. `info` connects to all three and reports "Empty Schema": Flyway sees the existing
  objects but has no history table, which is what exercise 1 (baseline) addresses.
- **Paid features needed:** none.

## 1. Adopt the existing database
