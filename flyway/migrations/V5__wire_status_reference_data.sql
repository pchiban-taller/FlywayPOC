-- Exercise 5: reference data versioned with the schema. One new status and one changed description.
INSERT INTO dbo.tblWireStatus (code, description) VALUES ('C', 'Cancelled');

UPDATE dbo.tblWireStatus SET description = 'Sent to the Fed' WHERE code = 'S';
GO
