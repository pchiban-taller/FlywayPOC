-- Repeatable migration: the current definition of dbo.fnNetTarget. Edit this file in place; Flyway runs it
-- again whenever its checksum changes, after all versioned migrations. R__ files run in description
-- order, which is why the names carry 10/20/30/40: function, then the view that uses it, then the rest.
GO
CREATE OR ALTER FUNCTION dbo.fnNetTarget (@aba_no varchar(9))
RETURNS money
AS
BEGIN
    RETURN (SELECT target_balance FROM dbo.tblClients WHERE aba_no = @aba_no);
END;
GO
