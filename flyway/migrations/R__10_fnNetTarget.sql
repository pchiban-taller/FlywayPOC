-- Repeatable migration: the current definition of dbo.fnNetTarget. Edit this file in place; Flyway runs it
-- again whenever its checksum changes, after all versioned migrations. R__ files run in description
-- order, which is why the names carry 10/20/30/40: function, then the view that uses it, then the rest.
GO
-- The net target is now the target balance minus the client's approved wires, entered up to @as_of, that
-- are not in a batch yet. The new @as_of parameter means dbo.vwPendingWires must change with it, after it.
CREATE OR ALTER FUNCTION dbo.fnNetTarget (@aba_no varchar(9), @as_of datetime)
RETURNS money
AS
BEGIN
    RETURN (SELECT c.target_balance - ISNULL(SUM(w.amount), 0)
              FROM dbo.tblClients c
              LEFT JOIN dbo.tblWires w
                     ON w.aba_no = c.aba_no
                    AND w.status = 'A'
                    AND w.date_entered <= @as_of
                    AND NOT EXISTS (SELECT 1 FROM dbo.tblWireBatchItems b WHERE b.xfer_id = w.xfer_id)
             WHERE c.aba_no = @aba_no
             GROUP BY c.target_balance);
END;
GO
