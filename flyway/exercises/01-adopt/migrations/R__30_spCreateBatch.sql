-- Repeatable migration: the current definition of dbo.spCreateBatch (uses dbo.vwPendingWires).
GO
CREATE OR ALTER PROCEDURE dbo.spCreateBatch
    @batch_id int
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.tblWireBatchItems (xfer_id, batch_id, status)
    SELECT p.xfer_id, @batch_id, 'A'
      FROM dbo.vwPendingWires p;
    SELECT @@ROWCOUNT AS wires_in_batch;
END;
GO
