/*
Ventana A de SSMS. Ejecutar la carga antes de los índices.
Mientras corre, ejecutar la sección 1 del script 04 desde una ventana B.
*/
USE DiagnosticLab;
GO
IF DB_NAME() <> N'DiagnosticLab' OR NOT EXISTS (
    SELECT 1 FROM sys.extended_properties
    WHERE class = 0 AND name = N'SQLTuningLab'
      AND CONVERT(nvarchar(40), value) = N'65318A-Lab01'
)
    THROW 51001, N'Esta base no está identificada como 65318A-Lab01.', 1;

SET NOCOUNT ON;
DECLARE @duration_seconds int = 15;
DECLARE @iterations int = 0;
DECLARE @finish datetime2(7);

SELECT CONVERT(int, @@SPID) AS WorkloadSessionId;

DROP TABLE IF EXISTS #Lab01_WaitsBefore, #Lab01_WaitsAfter, #Lab01_Rows, #Lab01_Totals;
SELECT wait_type, waiting_tasks_count, wait_time_ms, signal_wait_time_ms
INTO #Lab01_WaitsBefore
FROM sys.dm_exec_session_wait_stats
WHERE session_id = @@SPID;

CREATE TABLE #Lab01_Rows
    (TransactionID int, TransactionDate date, Amount decimal(12,2));
CREATE TABLE #Lab01_Totals
    (ProductID int, TotalAmount decimal(38,2), Transactions int);

SET @finish = DATEADD(second, @duration_seconds, SYSDATETIME());
WHILE SYSDATETIME() < @finish
BEGIN
    INSERT #Lab01_Rows EXEC dbo.Lab01_QueryA;
    INSERT #Lab01_Totals EXEC dbo.Lab01_QueryB;
    INSERT #Lab01_Rows EXEC dbo.Lab01_QueryC;
    TRUNCATE TABLE #Lab01_Rows;
    TRUNCATE TABLE #Lab01_Totals;
    SET @iterations += 1;
END;

SELECT wait_type, waiting_tasks_count, wait_time_ms, signal_wait_time_ms
INTO #Lab01_WaitsAfter
FROM sys.dm_exec_session_wait_stats
WHERE session_id = @@SPID;

SELECT @@SPID AS WorkloadSessionId, @iterations AS WorkloadIterations;
SELECT TOP (15)
       a.wait_type,
       a.waiting_tasks_count - COALESCE(b.waiting_tasks_count, 0) AS wait_count_delta,
       a.wait_time_ms - COALESCE(b.wait_time_ms, 0) AS wait_time_ms_delta,
       a.signal_wait_time_ms - COALESCE(b.signal_wait_time_ms, 0) AS signal_wait_ms_delta
FROM #Lab01_WaitsAfter AS a
LEFT JOIN #Lab01_WaitsBefore AS b ON b.wait_type = a.wait_type
WHERE a.wait_time_ms > COALESCE(b.wait_time_ms, 0)
ORDER BY wait_time_ms_delta DESC, a.wait_type;

DROP TABLE #Lab01_WaitsBefore, #Lab01_WaitsAfter, #Lab01_Rows, #Lab01_Totals;
