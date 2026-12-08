/*
Sección 1: ejecutar en la ventana B mientras corre 03.
Secciones 2 y 3: volver a ejecutar después de las mediciones de cada fase.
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

-- 1. Solicitudes activas en DiagnosticLab.
SELECT r.session_id, r.status, r.cpu_time AS cpu_ms,
       r.total_elapsed_time AS elapsed_ms, r.logical_reads,
       r.wait_type, r.wait_time AS wait_ms, r.blocking_session_id,
       DB_NAME(r.database_id) AS database_name,
       LTRIM(SUBSTRING(t.text, (r.statement_start_offset / 2) + 1,
           ((CASE r.statement_end_offset
                 WHEN -1 THEN DATALENGTH(t.text)
                 ELSE r.statement_end_offset
             END - r.statement_start_offset) / 2) + 1)) AS current_statement
FROM sys.dm_exec_requests AS r
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) AS t
WHERE r.database_id = DB_ID() AND r.session_id <> @@SPID
ORDER BY r.cpu_time DESC, r.logical_reads DESC;

-- 2. Promedios de los tres procedimientos en la caché de planes.
-- CPU y duración se almacenan en microsegundos y se muestran en ms.
SELECT OBJECT_NAME(t.objectid, t.dbid) AS workload_query,
       q.execution_count,
       CONVERT(decimal(18,2), 1.0 * q.total_logical_reads / q.execution_count) AS avg_logical_reads,
       CONVERT(decimal(18,3), q.total_worker_time / 1000.0 / q.execution_count) AS avg_cpu_ms,
       CONVERT(decimal(18,3), q.total_elapsed_time / 1000.0 / q.execution_count) AS avg_elapsed_ms,
       q.last_execution_time
FROM sys.dm_exec_query_stats AS q
CROSS APPLY sys.dm_exec_sql_text(q.sql_handle) AS t
WHERE t.dbid = DB_ID()
  AND t.objectid IN (OBJECT_ID(N'dbo.Lab01_QueryA'),
                     OBJECT_ID(N'dbo.Lab01_QueryB'),
                     OBJECT_ID(N'dbo.Lab01_QueryC'))
ORDER BY avg_logical_reads DESC, workload_query;

-- 3. Query Store. Agrupa por plan y pondera cada promedio por sus ejecuciones.
EXEC sys.sp_query_store_flush_db;

;WITH XMLNAMESPACES (DEFAULT 'http://schemas.microsoft.com/sqlserver/2004/07/showplan'),
PlanRuntime AS
(
    SELECT plan_id, SUM(count_executions) AS executions,
           SUM(avg_logical_io_reads * count_executions) AS weighted_reads,
           SUM(avg_duration * count_executions) AS weighted_duration_us,
           SUM(avg_cpu_time * count_executions) AS weighted_cpu_us,
           MAX(last_execution_time) AS last_execution_time
    FROM sys.query_store_runtime_stats
    WHERE execution_type = 0
    GROUP BY plan_id
)
SELECT OBJECT_NAME(q.object_id) AS workload_query, q.query_id, p.plan_id,
       CASE WHEN x.plan_xml.exist('//RelOp[@PhysicalOp="Table Scan"]') = 1 THEN N'Table Scan'
            WHEN x.plan_xml.exist('//RelOp[@PhysicalOp="Index Seek"]') = 1 THEN N'Index Seek'
            ELSE N'Otro / revisar plan' END AS access_operator,
       r.executions,
       CONVERT(decimal(18,2), r.weighted_reads / NULLIF(r.executions, 0)) AS avg_logical_reads,
       CONVERT(decimal(18,3), r.weighted_duration_us / NULLIF(r.executions, 0) / 1000) AS avg_duration_ms,
       CONVERT(decimal(18,3), r.weighted_cpu_us / NULLIF(r.executions, 0) / 1000) AS avg_cpu_ms,
       r.last_execution_time,
       qt.query_sql_text
FROM sys.query_store_query AS q
JOIN sys.query_store_query_text AS qt ON qt.query_text_id = q.query_text_id
JOIN sys.query_store_plan AS p ON p.query_id = q.query_id
JOIN PlanRuntime AS r ON r.plan_id = p.plan_id
CROSS APPLY (SELECT TRY_CONVERT(xml, p.query_plan) AS plan_xml) AS x
WHERE q.object_id IN (OBJECT_ID(N'dbo.Lab01_QueryA'),
                      OBJECT_ID(N'dbo.Lab01_QueryB'),
                      OBJECT_ID(N'dbo.Lab01_QueryC'))
ORDER BY workload_query, p.plan_id;
