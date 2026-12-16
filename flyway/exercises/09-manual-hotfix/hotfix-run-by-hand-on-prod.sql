-- Exercise 9: NOT a migration. Run it by hand in SSMS on POCBank_prod (127.0.0.1,14333), after exercise 8,
-- to play a production hotfix done outside Flyway. Then run the next deploy and record what Flyway does.
--
-- The hotfix: clients with no target balance (THIRD POC CREDIT UNION) must not have wires batched.
-- It is migrations/R__30_spCreateBatch.sql as of exercise 6, plus one condition.
CREATE OR ALTER PROCEDURE dbo.spCreateBatch
    @batch_id   int,
    @max_amount money = NULL    -- larger wires stay out of the batch for manual review; NULL takes all
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.tblWireBatchItems (xfer_id, batch_id, status)
    SELECT p.xfer_id, @batch_id, 'A'
      FROM dbo.vwPendingWires p
     WHERE (@max_amount IS NULL OR p.amount <= @max_amount)
       AND p.target_balance > 0;     -- HOTFIX

    -- One row per client in the batch, instead of a bare count.
    SELECT c.bank_name,
           COUNT(*)      AS wires,
           SUM(w.amount) AS total_amount
      FROM dbo.tblWireBatchItems b
      JOIN dbo.tblWires w   ON w.xfer_id = b.xfer_id
      JOIN dbo.tblClients c ON c.aba_no = w.aba_no
     WHERE b.batch_id = @batch_id
     GROUP BY c.bank_name
     ORDER BY c.bank_name;
END;
GO
