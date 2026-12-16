# Exercise scripts

The migrations for the twelve exercises of the POC plan, staged one folder per exercise. They are not all in
`../migrations` at once because procedures, views, functions and the trigger are **repeatable migrations**
(`R__*.sql`): one file per object, edited in place, so exercises 3, 4 and 6 change the same files. Each
folder holds the files as they are after that exercise.

For each exercise: copy its files into `migrations/`, look at the diff, commit, deploy.

```bash
cp -R exercises/03-procedure/migrations/. migrations/
git diff                        # exercise 3: the reviewer sees the procedure's real diff
flyway migrate                  # dev; add -environment=qa or -environment=prod
```

## Conventions

- `V<n>__*.sql`: versioned, runs once, never edited after it ran. Table changes and data. `<n>` is the
  exercise number, so the history reads as the exercise list.
- `R__<nn>_<object>.sql`: repeatable, one per programmable object. Flyway runs it again whenever its
  checksum changes, after all versioned migrations, in description order: `10` function, `20` view (uses the
  function), `30` procedure (uses the view), `40` trigger. Each uses `CREATE OR ALTER`.
- `V1__existing_database.sql` is `00-existing-database.sql`. Existing databases skip it (baseline at
  version 1); an empty database runs it, which is how CI builds a throwaway copy (exercise 12).

## The steps

| # | Folder | What it changes | Run |
|---|---|---|---|
| 1 | `01-adopt` | V1 (the existing database) and the four `R__` files with today's definitions | `flyway baseline -baselineVersion=1` on dev, qa, prod; then `flyway migrate`, which records the `R__` files (the definitions are the same, so nothing changes) |
| 2 | `02-table-change` | V2: `tblWires.imad varchar(22) NULL` and `IX_tblWires_imad` | `flyway migrate` (dev only) |
| 3 | `03-procedure` | `spCreateBatch`: optional `@max_amount`, returns one row per client | `flyway migrate` |
| 4 | `04-function-and-view` | `fnNetTarget` gets `@as_of` and deducts unbatched approved wires; the view passes it and shows `target_balance` | `flyway migrate`: `R__10` runs before `R__20` |
| 5 | `05-reference-data` | V5: status `C` Cancelled; `S` becomes "Sent to the Fed" | `flyway migrate` |
| 6 | `06-rename-column` | V6: `sp_rename` `client_name` to `bank_name`; the view and procedure use `bank_name` | `flyway migrate`: V6, then `R__20` and `R__30` in the same run |
| 7 | `07-parallel-branches` | `branch-a` and `branch-b`, each a `V7__` made from V6 on its own branch | Create both branches, merge both, run `flyway migrate`: it fails with "Found more than one migration with version 7". Resolving it (for example, renaming one to `V7.1__`) is the exercise |
| 8 | (none) | Deploy to qa, then prod | `flyway info -environment=qa`, then `migrate`; same for prod. Community has no dry run: the SQL you see is the files |
| 9 | `09-manual-hotfix` | **Not a migration.** Run `hotfix-run-by-hand-on-prod.sql` in SSMS on prod | Then `flyway validate` and `flyway migrate -environment=prod` and record what happens |
| 10 | `10-rollback` | V10 drops `imad` and its index: Community has no undo, so it fixes forward | `flyway migrate -environment=qa` |
| 11 | (none) | Restore prod over qa | `../docker/backup.sh prod`, then `../docker/restore.sh --from prod qa`, then `flyway info -environment=qa` and `migrate` |
| 12 | (none) | GitHub Actions workflow | Not written yet |

## Tested

The whole sequence was run on a throwaway SQL Server 2022 with Flyway OSS 13.13.0 and the settings of
`../flyway.toml` (except `errorOverrides`: see below), on two databases: one loaded from
`00-existing-database.sql` (baseline, then each step) and one empty (everything in one `migrate`). Both
ended at v10 with the same objects. What it showed, for the notes:

- Exercise 1: baseline at version 1, then `migrate` applies the four `R__` files; `info` lists V1 as
  "Ignored (Baseline)".
- Exercise 6: `sp_rename` prints a "Caution" warning (error 15477, severity 10); Flyway shows it and goes on.
- Exercise 7: merging both branches as they are fails validation on the duplicate version 7.
- Exercise 9: after the manual hotfix, `validate` passes and `migrate` says "up to date": Community does not
  see the change, and the hotfix stays until someone edits `R__30_spCreateBatch.sql`, which then silently
  replaces it.
- `errorOverrides` (written by Flyway Desktop into `flyway.toml`) makes the OSS CLI refuse to run:
  "Flyway Redgate Edition Required: errorOverrides is not supported by OSS Edition".
