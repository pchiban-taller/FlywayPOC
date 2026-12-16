-- 00-existing-database.sql
-- Starting point of the Flyway vs Liquibase POCs: the "existing production" POCBank database, a small
-- slice shaped like PCBBWeb. Plain SQL, created OUTSIDE both tools: exercise 1 is to adopt it as it is.
--
-- Run it once on each EMPTY database: POCBank_dev, POCBank_qa and POCBank_prod. Same image for both POCs:
--
--   export SA_PASSWORD='<choose a strong password>'
--   docker run -d --name pocbank -e ACCEPT_EULA=Y -e MSSQL_SA_PASSWORD="$SA_PASSWORD" -p 1433:1433 \
--     mcr.microsoft.com/mssql/server:2022-latest
--   docker cp 00-existing-database.sql pocbank:/tmp/00-existing-database.sql
--   for db in POCBank_dev POCBank_qa POCBank_prod; do
--     docker exec pocbank /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SA_PASSWORD" -Q "CREATE DATABASE $db"
--     docker exec pocbank /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SA_PASSWORD" -d $db -b -i /tmp/00-existing-database.sql
--   done
--
-- What is here, and which exercise uses it:
--   tblClients         master data, like tblPCBBClients            ex. 6 (rename client_name)
--   tblWireStatus      reference rows, versioned with the schema   ex. 5
--   tblWires           main transactional table, with a trigger    ex. 2 (new column and index)
--   tblWireBatchItems  child table with foreign keys               used by spCreateBatch
--   trWires_Version    trigger, as QA has on its wire tables
--   fnNetTarget        function used by the view                   ex. 4
--   vwPendingWires     view that uses the function and client_name ex. 4, 6
--   spCreateBatch      procedure that uses the view                ex. 3, 9

SET NOCOUNT ON;
GO

-- ---------------------------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------------------------
CREATE TABLE dbo.tblClients (
    aba_no          varchar(9)   NOT NULL CONSTRAINT PK_tblClients PRIMARY KEY,
    client_name     varchar(140) NOT NULL,
    target_balance  money        NOT NULL CONSTRAINT DF_tblClients_target_balance DEFAULT 0,
    last_mod        datetime     NOT NULL CONSTRAINT DF_tblClients_last_mod DEFAULT GETDATE(),
    CONSTRAINT CK_tblClients_aba_no CHECK (LEN(aba_no) = 9)
);
GO

CREATE TABLE dbo.tblWireStatus (
    code         char(1)     NOT NULL CONSTRAINT PK_tblWireStatus PRIMARY KEY,
    description  varchar(50) NOT NULL
);
GO

CREATE TABLE dbo.tblWires (
    xfer_id       int          NOT NULL IDENTITY(1, 1) CONSTRAINT PK_tblWires PRIMARY KEY,
    aba_no        varchar(9)   NOT NULL CONSTRAINT FK_tblWires_tblClients REFERENCES dbo.tblClients (aba_no),
    amount        money        NOT NULL,
    status        char(1)      NOT NULL CONSTRAINT FK_tblWires_tblWireStatus REFERENCES dbo.tblWireStatus (code),
    date_entered  datetime     NOT NULL CONSTRAINT DF_tblWires_date_entered DEFAULT GETDATE(),
    local_notes   varchar(150) NULL,
    version       int          NOT NULL CONSTRAINT DF_tblWires_version DEFAULT 0,
    CONSTRAINT CK_tblWires_amount CHECK (amount BETWEEN 1 AND 9000000000)
);
GO

CREATE TABLE dbo.tblWireBatchItems (
    xfer_id   int      NOT NULL CONSTRAINT PK_tblWireBatchItems PRIMARY KEY
                                CONSTRAINT FK_tblWireBatchItems_tblWires REFERENCES dbo.tblWires (xfer_id),
    batch_id  int      NOT NULL,
    status    char(1)  NOT NULL CONSTRAINT FK_tblWireBatchItems_tblWireStatus REFERENCES dbo.tblWireStatus (code),
    last_mod  datetime NOT NULL CONSTRAINT DF_tblWireBatchItems_last_mod DEFAULT GETDATE()
);
GO

-- ---------------------------------------------------------------------------------------------
-- Trigger: every update of a wire bumps its version, as the QA wire tables do.
-- ---------------------------------------------------------------------------------------------
CREATE TRIGGER dbo.trWires_Version ON dbo.tblWires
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

-- ---------------------------------------------------------------------------------------------
-- Function: the client's net target balance (here just the target; exercise 4 changes the rule).
-- ---------------------------------------------------------------------------------------------
CREATE FUNCTION dbo.fnNetTarget (@aba_no varchar(9))
RETURNS money
AS
BEGIN
    RETURN (SELECT target_balance FROM dbo.tblClients WHERE aba_no = @aba_no);
END;
GO

-- ---------------------------------------------------------------------------------------------
-- View: approved wires not yet in a batch, with the client name and its net target.
-- ---------------------------------------------------------------------------------------------
CREATE VIEW dbo.vwPendingWires
AS
SELECT w.xfer_id,
       w.aba_no,
       c.client_name,
       w.amount,
       dbo.fnNetTarget(w.aba_no) AS net_target,
       w.date_entered
  FROM dbo.tblWires w
  JOIN dbo.tblClients c ON c.aba_no = w.aba_no
 WHERE w.status = 'A'
   AND NOT EXISTS (SELECT 1 FROM dbo.tblWireBatchItems b WHERE b.xfer_id = w.xfer_id);
GO

-- ---------------------------------------------------------------------------------------------
-- Procedure: puts every pending wire in a new batch and returns how many it took.
-- ---------------------------------------------------------------------------------------------
CREATE PROCEDURE dbo.spCreateBatch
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

-- ---------------------------------------------------------------------------------------------
-- Data: reference rows and a few sample rows.
-- ---------------------------------------------------------------------------------------------
INSERT INTO dbo.tblWireStatus (code, description) VALUES
    ('O', 'Open'),
    ('A', 'Approved'),
    ('R', 'Rejected'),
    ('S', 'Sent');

INSERT INTO dbo.tblClients (aba_no, client_name, target_balance) VALUES
    ('111000001', 'FIRST POC BANK', 250000.00),
    ('111000002', 'SECOND POC BANK', 1500000.00),
    ('111000003', 'THIRD POC CREDIT UNION', 0.00);

INSERT INTO dbo.tblWires (aba_no, amount, status, local_notes) VALUES
    ('111000001',  1250.00, 'A', 'POC sample'),
    ('111000001', 25000.00, 'A', 'POC sample'),
    ('111000002',   310.50, 'A', 'POC sample'),
    ('111000002', 67000.00, 'O', 'POC sample'),
    ('111000003',  5000.00, 'A', 'POC sample'),
    ('111000003',  2199.99, 'R', 'POC sample');
GO

-- One batch already exists, as in any live database.
EXEC dbo.spCreateBatch @batch_id = 1;
GO
-- The wire left open is approved afterwards: the trigger bumps its version to 1, and it is the one
-- wire vwPendingWires lists when the POCs start.
UPDATE dbo.tblWires SET status = 'A' WHERE aba_no = '111000002' AND amount = 67000.00;
GO
