-- Ejecutar antes y después del script 05. En SSMS, Ctrl+M activa el plan real.
USE DiagnosticLab;
GO
IF DB_NAME() <> N'DiagnosticLab' OR NOT EXISTS (
    SELECT 1 FROM sys.extended_properties
    WHERE class = 0 AND name = N'SQLTuningLab'
      AND CONVERT(nvarchar(40), value) = N'65318A-Lab01'
)
    THROW 51001, N'Esta base no está identificada como 65318A-Lab01.', 1;

PRINT N'Consulta A | Búsqueda de transacciones del cliente 1234';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.Lab01_QueryA;

PRINT N'Consulta B | Ventas por producto en dos días';
EXEC dbo.Lab01_QueryB;

PRINT N'Consulta C | Transacciones pendientes de la primera semana';
EXEC dbo.Lab01_QueryC;

SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
