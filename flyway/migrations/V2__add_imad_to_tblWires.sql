-- Exercise 2: the everyday table change, a nullable column and an index on tblWires.
-- imad: the Fedwire Input Message Accountability Data the Fed assigns once it accepts the wire.
ALTER TABLE dbo.tblWires ADD imad varchar(22) NULL;
GO
CREATE INDEX IX_tblWires_imad ON dbo.tblWires (imad);
GO
