-- Repeatable migration: the current definition of dbo.trWires_Version on dbo.tblWires.
GO
CREATE OR ALTER TRIGGER dbo.trWires_Version ON dbo.tblWires
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(version) RETURN;
    UPDATE w
       SET version = w.version + 1
      FROM dbo.tblWires w
      JOIN inserted i ON i.xfer_id = w.xfer_id;
END;
GO
