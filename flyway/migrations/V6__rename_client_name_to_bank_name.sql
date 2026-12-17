-- Exercise 6: rename tblClients.client_name to bank_name, keeping the data. sp_rename changes only the name;
-- a schema compare would see "drop client_name, add bank_name" and lose the data.
-- dbo.vwPendingWires and dbo.spCreateBatch use the column: their R__ files change in this same commit, and
-- Flyway runs them right after this migration, in the same `migrate`.
EXEC sp_rename 'dbo.tblClients.client_name', 'bank_name', 'COLUMN';
GO
