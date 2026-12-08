USE DiagnosticLab;
-- Ejecutar solo después de registrar las mediciones iniciales.
GO
IF DB_NAME() <> N'DiagnosticLab' OR NOT EXISTS (
    SELECT 1 FROM sys.extended_properties
    WHERE class = 0 AND name = N'SQLTuningLab'
      AND CONVERT(nvarchar(40), value) = N'65318A-Lab01'
)
    THROW 51001, N'Esta base no está identificada como 65318A-Lab01.', 1;

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

IF NOT EXISTS (SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.SalesTransactions')
      AND name = N'IX_SalesTransactions_CustomerID')
    CREATE NONCLUSTERED INDEX IX_SalesTransactions_CustomerID
        ON dbo.SalesTransactions (CustomerID)
        INCLUDE (TransactionID, TransactionDate, Amount);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.SalesTransactions')
      AND name = N'IX_SalesTransactions_TransactionDate')
    CREATE NONCLUSTERED INDEX IX_SalesTransactions_TransactionDate
        ON dbo.SalesTransactions (TransactionDate, ProductID)
        INCLUDE (Amount);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.SalesTransactions')
      AND name = N'IX_SalesTransactions_Status_Date')
    CREATE NONCLUSTERED INDEX IX_SalesTransactions_Status_Date
        ON dbo.SalesTransactions ([Status], TransactionDate)
        INCLUDE (TransactionID, Amount);

COMMIT TRANSACTION;

-- Marcar únicamente los procedimientos de la práctica para recompilación.
EXEC sys.sp_recompile N'dbo.Lab01_QueryA';
EXEC sys.sp_recompile N'dbo.Lab01_QueryB';
EXEC sys.sp_recompile N'dbo.Lab01_QueryC';

SELECT name, type_desc
FROM sys.indexes
WHERE object_id = OBJECT_ID(N'dbo.SalesTransactions') AND index_id > 0
ORDER BY index_id;
