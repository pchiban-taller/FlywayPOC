-- Exercise 10: undo exercise 2. Undo migrations (U2__...) are a Teams feature, so Community fixes forward:
-- a new migration that reverses V2. It goes to every environment that runs `migrate`, not only qa.
DROP INDEX IX_tblWires_imad ON dbo.tblWires;
GO
ALTER TABLE dbo.tblWires DROP COLUMN imad;
GO
