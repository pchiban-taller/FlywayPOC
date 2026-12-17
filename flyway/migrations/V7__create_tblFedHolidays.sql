-- Exercise 7, branch B: both developers start from V6 and each picks the next number, 7.
CREATE TABLE dbo.tblFedHolidays (
    holiday_date  date        NOT NULL CONSTRAINT PK_tblFedHolidays PRIMARY KEY,
    description   varchar(50) NOT NULL
);
GO

INSERT INTO dbo.tblFedHolidays (holiday_date, description) VALUES
    ('2027-01-01', 'New Year''s Day'),
    ('2027-01-18', 'Birthday of Martin Luther King, Jr.'),
    ('2027-02-15', 'Washington''s Birthday'),
    ('2027-05-31', 'Memorial Day');
GO
