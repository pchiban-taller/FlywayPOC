-- Repeatable migration: the current definition of dbo.vwPendingWires (uses dbo.fnNetTarget).
GO
CREATE OR ALTER VIEW dbo.vwPendingWires
AS
SELECT w.xfer_id,
       w.aba_no,
       c.client_name,
       w.amount,
       c.target_balance,
       dbo.fnNetTarget(w.aba_no, w.date_entered) AS net_target,
       w.date_entered
  FROM dbo.tblWires w
  JOIN dbo.tblClients c ON c.aba_no = w.aba_no
 WHERE w.status = 'A'
   AND NOT EXISTS (SELECT 1 FROM dbo.tblWireBatchItems b WHERE b.xfer_id = w.xfer_id);
GO
