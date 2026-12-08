/*
65318A | Laboratorio 1 | Crear la base de práctica.
Ejecutar una vez en una instancia de laboratorio con una cuenta que pueda crear bases.
*/
USE master;
GO
IF DB_ID(N'DiagnosticLab') IS NOT NULL
    THROW 51000, N'DiagnosticLab ya existe. El script de preparación no reemplaza la base existente.', 1;

EXEC (N'CREATE DATABASE [DiagnosticLab];');
EXEC (N'ALTER DATABASE [DiagnosticLab] SET AUTO_CLOSE OFF;');
EXEC (N'ALTER DATABASE [DiagnosticLab] SET QUERY_STORE = ON
    (OPERATION_MODE = READ_WRITE, QUERY_CAPTURE_MODE = ALL,
     INTERVAL_LENGTH_MINUTES = 5, MAX_STORAGE_SIZE_MB = 100);');

EXEC [DiagnosticLab].sys.sp_executesql N'
    EXEC sys.sp_addextendedproperty
        @name = N''SQLTuningLab'',
        @value = N''65318A-Lab01'';';
GO
USE DiagnosticLab;
GO
IF DB_NAME() <> N'DiagnosticLab' OR NOT EXISTS (
    SELECT 1 FROM sys.extended_properties
    WHERE class = 0 AND name = N'SQLTuningLab'
      AND CONVERT(nvarchar(40), value) = N'65318A-Lab01'
)
    THROW 51001, N'No se encontró una base DiagnosticLab creada para esta práctica.', 1;

IF OBJECT_ID(N'dbo.SalesTransactions', N'U') IS NOT NULL
    THROW 51002, N'La tabla ya existe. Continúe con el script 02.', 1;

SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;

CREATE TABLE dbo.SalesTransactions
(
    TransactionID   int           NOT NULL,
    CustomerID      int           NOT NULL,
    ProductID       int           NOT NULL,
    TransactionDate date          NOT NULL,
    [Status]        varchar(10)   NOT NULL,
    Amount          decimal(12,2) NOT NULL,
    Notes           char(72)      NOT NULL
);

;WITH Digits(n) AS
(
    SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS d(n)
),
Numbers AS
(
    SELECT 1 + a.n + 10*b.n + 100*c.n + 1000*d.n + 10000*e.n AS n
    FROM Digits AS a CROSS JOIN Digits AS b CROSS JOIN Digits AS c
    CROSS JOIN Digits AS d CROSS JOIN Digits AS e
)
INSERT dbo.SalesTransactions
    (TransactionID, CustomerID, ProductID, TransactionDate, [Status], Amount, Notes)
SELECT n,
       1 + ((n - 1) % 10000),
       1 + (((n * 17) + (n / 365)) % 50),
       DATEADD(day, n % 365, CONVERT(date, '20250101')),
       CASE WHEN n % 97 = 0 THEN 'Pending'
            WHEN n % 31 = 0 THEN 'Returned'
            ELSE 'Completed' END,
       CONVERT(decimal(12,2), ((n * 73) % 100000 + 100) / 100.0),
       REPLICATE('X', 72)
FROM Numbers;

-- Cada procedimiento contiene una sola consulta y conserva el mismo texto
-- en la medición inicial y en la medición posterior.
EXEC (N'
CREATE PROCEDURE dbo.Lab01_QueryA
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TransactionID, TransactionDate, Amount
    FROM dbo.SalesTransactions
    WHERE CustomerID = 1234;
END;');

EXEC (N'
CREATE PROCEDURE dbo.Lab01_QueryB
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ProductID, SUM(Amount) AS TotalAmount, COUNT(*) AS Transactions
    FROM dbo.SalesTransactions
    WHERE TransactionDate >= ''20250110''
      AND TransactionDate <  ''20250112''
    GROUP BY ProductID
    ORDER BY TotalAmount DESC, ProductID;
END;');

EXEC (N'
CREATE PROCEDURE dbo.Lab01_QueryC
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TransactionID, TransactionDate, Amount
    FROM dbo.SalesTransactions
    WHERE [Status] = ''Pending''
      AND TransactionDate >= ''20250101''
      AND TransactionDate <  ''20250108'';
END;');

COMMIT TRANSACTION;

SELECT COUNT_BIG(*) AS TotalRows FROM dbo.SalesTransactions;
SELECT name, type_desc
FROM sys.indexes
WHERE object_id = OBJECT_ID(N'dbo.SalesTransactions');
SELECT actual_state_desc, query_capture_mode_desc
FROM sys.database_query_store_options;
